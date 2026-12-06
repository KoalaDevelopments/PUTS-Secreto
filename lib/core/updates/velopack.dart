import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:pub_semver/pub_semver.dart';

import 'app_updater.dart';

/// The Windows self-updater, on top of what the Velopack installer
/// (`vpk pack`) lays out:
///
/// ```text
/// %LocalAppData%\PutsSecreto\
///   Update.exe          applies updates and restarts the app
///   current\            the running version: puts_secreto.exe, sq.version
///   packages\           downloaded updates (*-full.nupkg)
/// ```
///
/// It follows the Velopack client (velopack/velopack, src/lib-rust,
/// `UpdateManager`) for full packages only: read `releases.<channel>.json`
/// from the feed, take the newest Full asset above the installed version,
/// download it into `packages\`, check size and SHA-256, then hand it to
/// `Update.exe apply`, which waits for this process to exit, swaps
/// `current\` and starts the app again. Pinned to the vpk version in
/// .github/workflows/windows.yml.

/// The installed app, read from `current\sq.version`.
@immutable
class VelopackManifest {
  const VelopackManifest({
    required this.id,
    required this.version,
    required this.channel,
  });

  /// Reads the nuspec XML that vpk writes to `sq.version`.
  factory VelopackManifest.parse(String nuspec) {
    String? tag(String name) =>
        RegExp('<$name>\\s*([^<]*?)\\s*</$name>').firstMatch(nuspec)?.group(1);
    final id = tag('id');
    final version = tag('version');
    if (id == null || id.isEmpty || version == null) {
      throw const FormatException('sq.version has no id or version');
    }
    final channel = tag('channel');
    return VelopackManifest(
      id: id,
      version: Version.parse(version),
      // vpk's default channel on Windows
      channel: channel == null || channel.isEmpty ? 'win' : channel,
    );
  }

  final String id;
  final Version version;
  final String channel;
}

/// Paths of a Velopack install.
@immutable
class VelopackInstall {
  const VelopackInstall({required this.root, required this.manifest});

  /// The install that [executable] runs from, or null when it doesn't run
  /// from one (`flutter run`, a zip, another installer).
  static VelopackInstall? locate(String executable) {
    final current = p.dirname(executable);
    if (p.basename(current).toLowerCase() != 'current') return null;
    final root = p.dirname(current);
    final manifest = File(p.join(current, 'sq.version'));
    if (!manifest.existsSync() ||
        !File(p.join(root, 'Update.exe')).existsSync() ||
        // portable zips can't update in place the same way
        File(p.join(root, '.portable')).existsSync()) {
      return null;
    }
    return VelopackInstall(
      root: root,
      manifest: VelopackManifest.parse(manifest.readAsStringSync()),
    );
  }

  final String root;
  final VelopackManifest manifest;

  String get updateExe => p.join(root, 'Update.exe');
  String get packagesDir => p.join(root, 'packages');
}

/// One entry of `releases.<channel>.json`.
@immutable
class VelopackAsset {
  const VelopackAsset({
    required this.packageId,
    required this.version,
    required this.type,
    required this.fileName,
    required this.sha1,
    required this.sha256,
    required this.size,
  });

  factory VelopackAsset.fromJson(Map<String, Object?> json) => VelopackAsset(
    packageId: json['PackageId'] as String? ?? '',
    version: json['Version'] as String? ?? '',
    type: json['Type'] as String? ?? '',
    fileName: json['FileName'] as String? ?? '',
    sha1: json['SHA1'] as String? ?? '',
    sha256: json['SHA256'] as String? ?? '',
    size: (json['Size'] as num?)?.toInt() ?? 0,
  );

  final String packageId;
  final String version;
  final String type;
  final String fileName;
  final String sha1;
  final String sha256;
  final int size;

  bool get isFull => type.toLowerCase() == 'full';

  /// The file name alone, so a feed entry can't write outside `packages\`.
  String get safeFileName => fileName
      .split(RegExp(r'[\\/]'))
      .last
      .replaceAll(RegExp(r'[<>:"|?*]'), '_');
}

/// The release feed.
abstract final class VelopackFeed {
  static String fileName(String channel) => 'releases.$channel.json';

  /// The newest Full asset in [json] newer than [installed], if any.
  static VelopackAsset? newerFull(String json, Version installed) {
    final assets = (jsonDecode(json) as Map<String, Object?>)['Assets'];
    if (assets is! List) return null;
    VelopackAsset? latest;
    Version? latestVersion;
    for (final entry in assets.whereType<Map<String, Object?>>()) {
      final asset = VelopackAsset.fromJson(entry);
      if (!asset.isFull) continue;
      final Version version;
      try {
        version = Version.parse(asset.version);
      } on FormatException {
        continue;
      }
      if (latestVersion == null || version > latestVersion) {
        latest = asset;
        latestVersion = version;
      }
    }
    return latestVersion != null && latestVersion > installed ? latest : null;
  }
}

/// Starts `Update.exe` detached, so it outlives this process.
typedef ProcessStarter = Future<void> Function(
  String executable,
  List<String> arguments,
);

Future<void> _startDetached(String executable, List<String> arguments) =>
    Process.start(executable, arguments, mode: ProcessStartMode.detached);

/// [AppUpdater] for a Velopack install on Windows.
class VelopackAppUpdater extends AppUpdater {
  VelopackAppUpdater({
    required this.install,
    required this.feedUrl,
    http.Client? client,
    ProcessStarter? startProcess,
    void Function(int code)? exitProcess,
    int? processId,
    super.interval,
  }) : _client = client ?? http.Client(),
       _startProcess = startProcess ?? _startDetached,
       _exit = exitProcess ?? exit,
       _pid = processId ?? pid;

  final VelopackInstall install;

  /// Where the feed and packages are, ending in `/`.
  final Uri feedUrl;

  final http.Client _client;
  final ProcessStarter _startProcess;
  final void Function(int code) _exit;
  final int _pid;

  String? _package;

  @override
  Future<void> performCheck() async {
    final manifest = install.manifest;
    final feed = await _client.get(
      feedUrl.resolve(VelopackFeed.fileName(manifest.channel)),
    );
    if (feed.statusCode != 200) {
      throw HttpException('feed answered ${feed.statusCode}');
    }
    final asset = VelopackFeed.newerFull(feed.body, manifest.version);
    if (asset == null) return;

    final dir = Directory(install.packagesDir)..createSync(recursive: true);
    final target = File(p.join(dir.path, asset.safeFileName));
    if (!(target.existsSync() && await _verify(target, asset))) {
      value = AppUpdateState(
        status: AppUpdateStatus.downloading,
        version: asset.version,
      );
      _deleteOtherPackages(dir, keep: target.path);
      await _download(asset, target);
    }
    _package = target.path;
    value = AppUpdateState(
      status: AppUpdateStatus.ready,
      version: asset.version,
      canRestart: true,
    );
  }

  Future<void> _download(VelopackAsset asset, File target) async {
    final partial = File('${target.path}.partial');
    final response = await _client.send(
      http.Request(
        'GET',
        feedUrl.resolve(Uri.encodeComponent(asset.safeFileName)),
      ),
    );
    if (response.statusCode != 200) {
      throw HttpException('package answered ${response.statusCode}');
    }
    final sink = partial.openWrite();
    try {
      await response.stream.pipe(sink);
    } finally {
      await sink.close();
    }
    if (!await _verify(partial, asset)) {
      partial.deleteSync();
      throw StateError('${asset.fileName} failed the size or checksum check');
    }
    if (target.existsSync()) target.deleteSync();
    partial.renameSync(target.path);
  }

  /// Size, then SHA-256, or SHA-1 for feeds without it, like Velopack.
  static Future<bool> _verify(File file, VelopackAsset asset) async {
    if (await file.length() != asset.size) return false;
    if (asset.sha256.isNotEmpty) {
      final digest = await sha256.bind(file.openRead()).first;
      return digest.toString() == asset.sha256.toLowerCase();
    }
    final digest = await sha1.bind(file.openRead()).first;
    return asset.sha1.isNotEmpty &&
        digest.toString() == asset.sha1.toLowerCase();
  }

  static void _deleteOtherPackages(Directory dir, {required String keep}) {
    for (final file in dir.listSync().whereType<File>()) {
      final name = p.basename(file.path);
      if (file.path != keep &&
          (name.endsWith('.nupkg') || name.endsWith('.partial'))) {
        try {
          file.deleteSync();
        } on FileSystemException {
          // in use or gone: harmless, the next check tries again
        }
      }
    }
  }

  /// Hands the package to `Update.exe apply`, which waits for this process
  /// to exit, installs it and starts the new version, then exits.
  @override
  Future<void> restartToUpdate() async {
    final package = _package;
    if (state.value.status != AppUpdateStatus.ready || package == null) return;
    value = AppUpdateState(
      status: AppUpdateStatus.applying,
      version: state.value.version,
      canRestart: true,
    );
    await _startProcess(install.updateExe, [
      'apply',
      '--package',
      package,
      '--waitPid',
      '$_pid',
      '--root',
      install.root,
      '--packageDir',
      install.packagesDir,
    ]);
    _exit(0);
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }
}
