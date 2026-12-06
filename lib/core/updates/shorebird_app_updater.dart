import 'package:shorebird_code_push/shorebird_code_push.dart';

import 'app_updater.dart';

/// Code push with Shorebird on Android, iOS and macOS.
///
/// Patches change Dart code only. A patch downloads in the background and
/// runs from the next cold start, so the person closes and opens the app;
/// the stores don't let an app restart itself.
///
/// Only builds made with `shorebird release` have the updater; in the others
/// (`flutter run`, `flutter build`) [ShorebirdUpdater.isAvailable] is false
/// and this stays at [AppUpdateStatus.none].
class ShorebirdAppUpdater extends AppUpdater {
  ShorebirdAppUpdater({ShorebirdUpdater? updater, super.interval})
    : _updater = updater ?? ShorebirdUpdater();

  final ShorebirdUpdater _updater;

  @override
  void start() {
    if (_updater.isAvailable) super.start();
  }

  @override
  Future<void> performCheck() async {
    if (!_updater.isAvailable) return;
    switch (await _updater.checkForUpdate()) {
      case UpdateStatus.outdated:
        value = const AppUpdateState(status: AppUpdateStatus.downloading);
        await _updater.update();
        await _ready();
      case UpdateStatus.restartRequired:
        await _ready();
      case UpdateStatus.upToDate || UpdateStatus.unavailable:
        break;
    }
  }

  Future<void> _ready() async {
    final next = await _updater.readNextPatch();
    value = AppUpdateState(
      status: AppUpdateStatus.ready,
      version: next == null ? null : 'patch ${next.number}',
    );
  }
}
