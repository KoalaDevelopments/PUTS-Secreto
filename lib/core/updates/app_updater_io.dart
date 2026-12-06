import 'dart:io';

import 'package:flutter/foundation.dart';

import 'app_updater.dart';
import 'shorebird_app_updater.dart';
import 'velopack.dart';

/// Where the Windows release feed is: the assets of the latest GitHub
/// Release, which .github/workflows/windows.yml publishes on every vX.Y.Z tag.
/// `--dart-define=UPDATE_FEED_URL=<url ending in />` points it elsewhere.
const _feedUrl = String.fromEnvironment(
  'UPDATE_FEED_URL',
  defaultValue: 'https://github.com/KoalaDevelopments/PUTS-Secreto/releases/latest/download/',
);

AppUpdater createAppUpdater() {
  if (!kReleaseMode) return NoAppUpdater();
  if (Platform.isWindows) {
    final VelopackInstall? install;
    try {
      install = VelopackInstall.locate(Platform.resolvedExecutable);
    } on FormatException {
      return NoAppUpdater();
    }
    if (install == null) return NoAppUpdater();
    return VelopackAppUpdater(install: install, feedUrl: Uri.parse(_feedUrl));
  }
  if (Platform.isAndroid || Platform.isIOS || Platform.isMacOS) {
    return ShorebirdAppUpdater();
  }
  return NoAppUpdater();
}
