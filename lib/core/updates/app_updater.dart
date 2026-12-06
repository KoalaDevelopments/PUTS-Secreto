import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'app_updater_stub.dart'
    if (dart.library.io) 'app_updater_io.dart'
    as platform;

/// Where an update outside the stores is.
enum AppUpdateStatus {
  /// No update, or this build can't update itself.
  none,

  /// An update is downloading in the background.
  downloading,

  /// An update is downloaded and waits for the app to restart.
  ready,

  /// The app is closing to install the update.
  applying,
}

/// The update state the UI shows.
@immutable
class AppUpdateState {
  const AppUpdateState({
    this.status = AppUpdateStatus.none,
    this.version,
    this.canRestart = false,
  });

  final AppUpdateStatus status;

  /// The version that will run after the restart, when the updater knows it.
  final String? version;

  /// Whether [AppUpdater.restartToUpdate] restarts the app by itself
  /// (Windows). Otherwise the person closes and opens the app again (code
  /// push on Android, iOS and macOS).
  final bool canRestart;

  @override
  bool operator ==(Object other) =>
      other is AppUpdateState &&
      other.status == status &&
      other.version == version &&
      other.canRestart == canRestart;

  @override
  int get hashCode => Object.hash(status, version, canRestart);

  @override
  String toString() => 'AppUpdateState($status, $version, $canRestart)';
}

/// Updates the app outside the stores: Velopack on Windows, Shorebird code
/// push on Android, iOS and macOS. On the web, in debug builds and in builds
/// that weren't packaged for updates, it stays at [AppUpdateStatus.none].
///
/// [start] checks right away, every [interval] and whenever the app comes
/// back to the foreground. Failures are silent: the next check tries again.
abstract class AppUpdater {
  AppUpdater({this.interval = const Duration(hours: 1)});

  /// The updater for this platform and build.
  factory AppUpdater.forPlatform() => platform.createAppUpdater();

  final Duration interval;

  final _state = ValueNotifier(const AppUpdateState());
  Timer? _timer;
  AppLifecycleListener? _lifecycle;
  Future<void>? _checking;

  ValueListenable<AppUpdateState> get state => _state;

  @protected
  set value(AppUpdateState value) => _state.value = value;

  /// Starts the periodic checks.
  void start() {
    if (_timer != null) return;
    _timer = Timer.periodic(interval, (_) => check());
    _lifecycle = AppLifecycleListener(onResume: check);
    check();
  }

  /// Checks for an update and downloads it. Concurrent calls share one check,
  /// and nothing is checked once an update is ready.
  Future<void> check() {
    if (_state.value.status == AppUpdateStatus.ready ||
        _state.value.status == AppUpdateStatus.applying) {
      return Future.value();
    }
    return _checking ??= _guardedCheck().whenComplete(() => _checking = null);
  }

  Future<void> _guardedCheck() async {
    try {
      await performCheck();
    } catch (error, stack) {
      // offline, feed down, bad download: the next check tries again
      debugPrint('AppUpdater: check failed: $error\n$stack');
      if (_state.value.status == AppUpdateStatus.downloading) {
        _state.value = const AppUpdateState();
      }
    }
  }

  /// Does one check, moving [value] through downloading to ready.
  @protected
  Future<void> performCheck();

  /// Installs the ready update and restarts, where [AppUpdateState.canRestart]
  /// says so. Does nothing otherwise.
  Future<void> restartToUpdate() async {}

  @mustCallSuper
  void dispose() {
    _timer?.cancel();
    _lifecycle?.dispose();
    _state.dispose();
  }
}

/// For platforms and builds that don't update themselves.
class NoAppUpdater extends AppUpdater {
  @override
  void start() {}

  @override
  Future<void> performCheck() async {}
}
