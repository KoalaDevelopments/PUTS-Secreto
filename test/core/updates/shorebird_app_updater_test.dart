import 'package:flutter_test/flutter_test.dart';
import 'package:puts_secreto/core/updates/app_updater.dart';
import 'package:puts_secreto/core/updates/shorebird_app_updater.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

class _FakeShorebird implements ShorebirdUpdater {
  _FakeShorebird({this.isAvailable = true, required this.status});

  @override
  final bool isAvailable;

  UpdateStatus status;
  var updates = 0;

  @override
  Future<UpdateStatus> checkForUpdate({UpdateTrack? track}) async => status;

  @override
  Future<void> update({UpdateTrack? track}) async {
    updates++;
    status = UpdateStatus.restartRequired;
  }

  @override
  Future<Patch?> readCurrentPatch() async => null;

  @override
  Future<Patch?> readNextPatch() async => const Patch(number: 3);
}

void main() {
  test('downloads an outdated patch and waits for a restart', () async {
    final shorebird = _FakeShorebird(status: UpdateStatus.outdated);
    final updater = ShorebirdAppUpdater(updater: shorebird);
    final states = <AppUpdateStatus>[];
    updater.state.addListener(() => states.add(updater.state.value.status));

    await updater.check();

    expect(shorebird.updates, 1);
    expect(states, [AppUpdateStatus.downloading, AppUpdateStatus.ready]);
    expect(updater.state.value.canRestart, isFalse);
    expect(updater.state.value.version, 'patch 3');
  });

  test('a patch downloaded at launch is ready right away', () async {
    final updater = ShorebirdAppUpdater(
      updater: _FakeShorebird(status: UpdateStatus.restartRequired),
    );
    await updater.check();
    expect(updater.state.value.status, AppUpdateStatus.ready);
  });

  test('nothing without the Shorebird engine or an update', () async {
    for (final shorebird in [
      _FakeShorebird(isAvailable: false, status: UpdateStatus.outdated),
      _FakeShorebird(status: UpdateStatus.upToDate),
    ]) {
      final updater = ShorebirdAppUpdater(updater: shorebird);
      await updater.check();
      expect(updater.state.value.status, AppUpdateStatus.none);
      expect(shorebird.updates, 0);
    }
  });

  test('a failed download goes back to no update', () async {
    final updater = ShorebirdAppUpdater(updater: _FailingShorebird());
    await updater.check();
    expect(updater.state.value.status, AppUpdateStatus.none);
  });
}

class _FailingShorebird extends _FakeShorebird {
  _FailingShorebird() : super(status: UpdateStatus.outdated);

  @override
  Future<void> update({UpdateTrack? track}) async =>
      throw const UpdateException(
        message: 'offline',
        reason: UpdateFailureReason.downloadFailed,
      );
}
