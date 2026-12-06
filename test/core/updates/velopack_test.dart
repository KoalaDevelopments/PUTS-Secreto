import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:pub_semver/pub_semver.dart';
import 'package:puts_secreto/core/updates/app_updater.dart';
import 'package:puts_secreto/core/updates/velopack.dart';

const _nuspec = '''<?xml version="1.0" encoding="utf-8"?>
<package xmlns="http://schemas.microsoft.com/packaging/2010/07/nuspec.xsd">
  <metadata>
    <id>PutsSecreto</id>
    <title>PUTS Secreto</title>
    <version>1.0.0</version>
    <channel>win</channel>
    <mainExe>puts_secreto.exe</mainExe>
  </metadata>
</package>''';

Map<String, Object?> _asset(
  String version, {
  String type = 'Full',
  List<int> bytes = const [],
  String? sha256Hex,
  int? size,
}) => {
  'PackageId': 'PutsSecreto',
  'Version': version,
  'Type': type,
  'FileName': 'PutsSecreto-$version-${type.toLowerCase()}.nupkg',
  'SHA1': sha1.convert(bytes).toString(),
  'SHA256': sha256Hex ?? sha256.convert(bytes).toString().toUpperCase(),
  'Size': size ?? bytes.length,
  'NotesMarkdown': '',
  'NotesHtml': '',
};

String _feed(List<Map<String, Object?>> assets) =>
    jsonEncode({'Assets': assets});

void main() {
  group('VelopackManifest', () {
    test('reads id, version and channel from sq.version', () {
      final manifest = VelopackManifest.parse(_nuspec);
      expect(manifest.id, 'PutsSecreto');
      expect(manifest.version, Version(1, 0, 0));
      expect(manifest.channel, 'win');
    });

    test('defaults the channel to win', () {
      final manifest = VelopackManifest.parse(
        '<package><metadata><id>A</id><version>2.1.0</version></metadata></package>',
      );
      expect(manifest.channel, 'win');
    });

    test('rejects a manifest without id or version', () {
      expect(
        () => VelopackManifest.parse('<package><id>A</id></package>'),
        throwsFormatException,
      );
    });
  });

  group('VelopackFeed.newerFull', () {
    test('takes the newest full release above the installed one', () {
      final asset = VelopackFeed.newerFull(
        _feed([
          _asset('1.0.0'),
          _asset('1.2.0'),
          _asset('1.3.0', type: 'Delta'),
          _asset('1.1.0'),
          _asset('not-a-version'),
        ]),
        Version(1, 0, 0),
      );
      expect(asset?.version, '1.2.0');
    });

    test('is null when the installed version is the newest', () {
      expect(
        VelopackFeed.newerFull(
          _feed([_asset('1.0.0'), _asset('0.9.0')]),
          Version(1, 0, 0),
        ),
        isNull,
      );
    });

    test('is null for an empty or odd feed', () {
      expect(VelopackFeed.newerFull('{}', Version(1, 0, 0)), isNull);
      expect(VelopackFeed.newerFull(_feed([]), Version(1, 0, 0)), isNull);
    });
  });

  test('safeFileName keeps feed entries inside the packages folder', () {
    final asset = VelopackAsset.fromJson({
      ..._asset('1.0.0'),
      'FileName': r'..\..\evil:name.nupkg',
    });
    expect(asset.safeFileName, 'evil_name.nupkg');
  });

  group('with an install on disk', () {
    late Directory root;
    late VelopackInstall install;

    setUp(() {
      root = Directory.systemTemp.createTempSync('velopack_test');
      Directory(p.join(root.path, 'current')).createSync();
      File(p.join(root.path, 'current', 'sq.version'))
          .writeAsStringSync(_nuspec);
      File(p.join(root.path, 'Update.exe')).writeAsStringSync('');
      install = VelopackInstall.locate(
        p.join(root.path, 'current', 'puts_secreto.exe'),
      )!;
    });

    tearDown(() => root.deleteSync(recursive: true));

    test('locate finds the root and manifest', () {
      expect(install.root, root.path);
      expect(install.updateExe, p.join(root.path, 'Update.exe'));
      expect(install.packagesDir, p.join(root.path, 'packages'));
      expect(install.manifest.version, Version(1, 0, 0));
    });

    test('locate is null outside an install', () {
      expect(VelopackInstall.locate(p.join(root.path, 'app.exe')), isNull);
      File(p.join(root.path, '.portable')).writeAsStringSync('');
      expect(
        VelopackInstall.locate(p.join(root.path, 'current', 'app.exe')),
        isNull,
      );
    });

    final package = utf8.encode('the new version');
    final feedUrl = Uri.parse('https://example.com/releases/latest/download/');

    VelopackAppUpdater updater(
      MockClient client, {
      List<List<String>>? started,
      List<int>? exits,
    }) => VelopackAppUpdater(
      install: install,
      feedUrl: feedUrl,
      client: client,
      startProcess: (exe, args) async => started?.add([exe, ...args]),
      exitProcess: (code) => exits?.add(code),
      processId: 4242,
    );

    test('downloads a newer release, then applies it and exits', () async {
      final requests = <Uri>[];
      final client = MockClient((request) async {
        requests.add(request.url);
        return switch (request.url.pathSegments.last) {
          'releases.win.json' => http.Response(
            _feed([_asset('1.0.0'), _asset('1.1.0', bytes: package)]),
            200,
          ),
          'PutsSecreto-1.1.0-full.nupkg' => http.Response.bytes(package, 200),
          _ => http.Response('', 404),
        };
      });
      final started = <List<String>>[];
      final exits = <int>[];
      final subject = updater(client, started: started, exits: exits);
      final states = <AppUpdateState>[];
      subject.state.addListener(() => states.add(subject.state.value));

      await subject.check();

      expect(requests, [
        feedUrl.resolve('releases.win.json'),
        feedUrl.resolve('PutsSecreto-1.1.0-full.nupkg'),
      ]);
      expect(states.map((s) => s.status), [
        AppUpdateStatus.downloading,
        AppUpdateStatus.ready,
      ]);
      expect(subject.state.value.canRestart, isTrue);
      expect(subject.state.value.version, '1.1.0');
      final target = p.join(
        install.packagesDir,
        'PutsSecreto-1.1.0-full.nupkg',
      );
      expect(File(target).readAsBytesSync(), package);

      await subject.restartToUpdate();
      expect(subject.state.value.status, AppUpdateStatus.applying);
      expect(started, [
        [
          install.updateExe,
          'apply',
          '--package',
          target,
          '--waitPid',
          '4242',
          '--root',
          root.path,
          '--packageDir',
          install.packagesDir,
        ],
      ]);
      expect(exits, [0]);
    });

    test('reuses a package already downloaded and drops old ones', () async {
      final dir = Directory(install.packagesDir)..createSync();
      File(p.join(dir.path, 'PutsSecreto-1.1.0-full.nupkg'))
          .writeAsBytesSync(package);
      final old = File(p.join(dir.path, 'PutsSecreto-0.9.0-full.nupkg'))
        ..writeAsStringSync('old');
      var downloads = 0;
      final client = MockClient((request) async {
        if (request.url.path.endsWith('.json')) {
          return http.Response(_feed([_asset('1.1.0', bytes: package)]), 200);
        }
        downloads++;
        return http.Response.bytes(package, 200);
      });
      final subject = updater(client);

      await subject.check();

      expect(downloads, 0);
      expect(subject.state.value.status, AppUpdateStatus.ready);
      // only cleaned before a download
      expect(old.existsSync(), isTrue);
    });

    test('rejects a package that fails the checksum', () async {
      final client = MockClient((request) async {
        if (request.url.path.endsWith('.json')) {
          return http.Response(
            _feed([
              _asset(
                '1.1.0',
                bytes: package,
                sha256Hex: sha256.convert([1, 2, 3]).toString(),
              ),
            ]),
            200,
          );
        }
        return http.Response.bytes(package, 200);
      });
      final subject = updater(client);

      await subject.check();

      expect(subject.state.value.status, AppUpdateStatus.none);
      expect(Directory(install.packagesDir).listSync(), isEmpty);
    });

    test('stays quiet when up to date or offline', () async {
      final upToDate = updater(
        MockClient((_) async => http.Response(_feed([_asset('1.0.0')]), 200)),
      );
      await upToDate.check();
      expect(upToDate.state.value.status, AppUpdateStatus.none);

      final offline = updater(
        MockClient((_) async => throw const SocketException('offline')),
      );
      await offline.check();
      expect(offline.state.value.status, AppUpdateStatus.none);
    });

    test('does not restart without a ready update', () async {
      final started = <List<String>>[];
      final subject = updater(
        MockClient((_) async => http.Response(_feed([]), 200)),
        started: started,
      );
      await subject.restartToUpdate();
      expect(started, isEmpty);
    });
  });
}
