import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:puts_secreto/data/mock_secreto_repository.dart';
import 'package:puts_secreto/ui/app.dart';

import 'helpers.dart';

void main() {
  late StreamController<String> links;

  setUp(() => links = StreamController<String>());
  // not awaited: close() waits for a listener, which some tests never add
  tearDown(() {
    links.close();
  });

  testWidgets('a link before joining fills in the code', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      PutsSecretoApp(
        repository: MockSecretoRepository(),
        inviteCodes: links.stream,
      ),
    );
    await settle(tester);
    expect(find.byKey(const Key('join.name')), findsNothing);

    links.add('PUTS26');
    await settle(tester);
    expect(find.text('Natal da Firma'), findsOneWidget);
    expect(find.byKey(const Key('join.name')), findsOneWidget);
  });

  testWidgets('a link to the current event says so', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      PutsSecretoApp(repository: await joined(), inviteCodes: links.stream),
    );
    await settle(tester);

    links.add('PUTS26');
    await settle(tester);
    expect(find.text('Você já está nesse amigo secreto.'), findsOneWidget);
    expect(find.byKey(const Key('join.code')), findsNothing);
  });

  testWidgets('a link to another event opens the join over the event', (
    tester,
  ) async {
    usePhone(tester);
    await tester.pumpWidget(
      PutsSecretoApp(repository: await joined(), inviteCodes: links.stream),
    );
    await settle(tester);

    links.add('ABC234');
    await settle(tester);
    expect(find.text('Novo convite'), findsOneWidget);
    expect(
      find.text('Não achamos nenhum amigo secreto com esse código.'),
      findsOneWidget,
    );

    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.text('Amigo secreto'), findsOneWidget);
  });

  testWidgets('a platform without link support is ignored', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      PutsSecretoApp(
        repository: MockSecretoRepository(),
        inviteCodes: Stream.error(UnimplementedError()),
      ),
    );
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('join.code')), findsOneWidget);
  });
}
