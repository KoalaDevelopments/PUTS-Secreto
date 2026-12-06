import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:puts_secreto/core/updates/app_updater.dart';
import 'package:puts_secreto/data/mock_secreto_repository.dart';
import 'package:puts_secreto/ui/app.dart';

import 'helpers.dart';

class _FakeUpdater extends AppUpdater {
  var restarts = 0;

  @override
  void start() {}

  @override
  Future<void> performCheck() async {}

  void emit(AppUpdateState state) => value = state;

  @override
  Future<void> restartToUpdate() async => restarts++;
}

void main() {
  final button = find.byKey(const Key('update.button'));

  testWidgets('shows the button only when an update is ready', (tester) async {
    usePhone(tester);
    final updater = _FakeUpdater();
    await tester.pumpWidget(
      PutsSecretoApp(repository: await joined(), updater: updater),
    );
    await settle(tester);
    expect(button, findsNothing);

    updater.emit(const AppUpdateState(status: AppUpdateStatus.downloading));
    await tester.pump();
    expect(button, findsNothing);

    updater.emit(
      const AppUpdateState(
        status: AppUpdateStatus.ready,
        version: '1.1.0',
        canRestart: true,
      ),
    );
    await tester.pump();
    expect(button, findsOneWidget);

    await tester.tap(button);
    await tester.pump();
    expect(updater.restarts, 1);
  });

  testWidgets('on the join screen too', (tester) async {
    usePhone(tester);
    final updater = _FakeUpdater()
      ..emit(
        const AppUpdateState(status: AppUpdateStatus.ready, canRestart: true),
      );
    await tester.pumpWidget(
      PutsSecretoApp(repository: MockSecretoRepository(), updater: updater),
    );
    await settle(tester);
    expect(button, findsOneWidget);
  });

  testWidgets('with code push, explains to reopen the app', (tester) async {
    usePhone(tester);
    final updater = _FakeUpdater()
      ..emit(const AppUpdateState(status: AppUpdateStatus.ready));
    await tester.pumpWidget(
      PutsSecretoApp(repository: await joined(), updater: updater),
    );
    await settle(tester);

    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Atualização pronta'), findsOneWidget);
    expect(updater.restarts, 0);
  });
}
