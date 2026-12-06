import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:puts_secreto/data/mock_secreto_repository.dart';

/// Lets futures and the KPixel transitions finish.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Scrolls to [finder] and taps it.
Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
}

/// A phone screen, 390 by 844.
void usePhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<MockSecretoRepository> joined({bool drawn = false}) async {
  final repository = MockSecretoRepository();
  await repository.joinEvent(code: 'PUTS26', name: 'Koala');
  if (drawn) repository.simulateDraw();
  return repository;
}
