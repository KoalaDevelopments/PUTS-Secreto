import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:puts_secreto/core/links/invite_link.dart';
import 'package:puts_secreto/data/mock_secreto_repository.dart';
import 'package:puts_secreto/ui/app.dart';

import 'helpers.dart';

void main() {
  late StreamController<InviteLink> links;

  setUp(() => links = StreamController<InviteLink>());
  // not awaited: close() waits for a listener, which some tests never add
  tearDown(() {
    links.close();
  });

  testWidgets('a link before joining fills in the code', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      PutsSecretoApp(
        repository: MockSecretoRepository(),
        inviteLinks: links.stream,
      ),
    );
    await settle(tester);
    expect(find.byKey(const Key('join.name')), findsNothing);

    links.add(const InviteLink('PUTS26'));
    await settle(tester);
    expect(find.text('Natal da Firma'), findsOneWidget);
    expect(find.byKey(const Key('join.name')), findsOneWidget);
  });

  testWidgets('a link to the current event says so', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      PutsSecretoApp(repository: await joined(), inviteLinks: links.stream),
    );
    await settle(tester);

    links.add(const InviteLink('PUTS26'));
    await settle(tester);
    expect(find.text('Você já está nesse amigo secreto.'), findsOneWidget);
    expect(find.byKey(const Key('join.code')), findsNothing);
  });

  testWidgets('a link to another event opens the join over the event', (
    tester,
  ) async {
    usePhone(tester);
    await tester.pumpWidget(
      PutsSecretoApp(repository: await joined(), inviteLinks: links.stream),
    );
    await settle(tester);

    links.add(const InviteLink('ABC234'));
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

  group('recovery', () {
    const recovery = InviteLink(
      'PUTS26',
      token: MockSecretoRepository.recoveryToken,
    );

    testWidgets('a recovery link before joining brings the event back', (
      tester,
    ) async {
      usePhone(tester);
      await tester.pumpWidget(
        PutsSecretoApp(
          repository: MockSecretoRepository(drawn: true),
          inviteLinks: links.stream,
        ),
      );
      await settle(tester);

      links.add(recovery);
      await settle(tester);
      expect(find.byKey(const Key('join.code')), findsNothing);
      expect(find.byKey(const Key('join.access')), findsNothing);
      expect(find.text('Amigo secreto'), findsOneWidget);
      expect(find.text('Acesso recuperado.'), findsOneWidget);
    });

    testWidgets('a revoked recovery link says so and keeps the field', (
      tester,
    ) async {
      usePhone(tester);
      await tester.pumpWidget(
        PutsSecretoApp(
          repository: MockSecretoRepository(),
          inviteLinks: links.stream,
        ),
      );
      await settle(tester);

      links.add(
        const InviteLink(
          'PUTS26',
          token: 'revoked-token-0123456789abcdefghijklmnop',
        ),
      );
      await settle(tester);
      expect(find.byKey(const Key('join.access')), findsOneWidget);
      expect(
        find.text(
          'Esse acesso não vale mais. Peça um novo para quem organiza.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('pasting the token on the join screen recovers', (
      tester,
    ) async {
      usePhone(tester);
      await tester.pumpWidget(
        PutsSecretoApp(repository: MockSecretoRepository()),
      );
      await settle(tester);

      await tapOn(tester, find.byKey(const Key('join.recover')));
      await settle(tester);
      await tester.tap(find.text('Recuperar acesso'));
      await settle(tester);
      expect(
        find.text(
          'Cole o link ou o código de acesso que quem organiza te mandou.',
        ),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const Key('join.access')),
        'https://secreto.puts.koaladevelopments.com/j/PUTS26'
        '#t=${MockSecretoRepository.recoveryToken}',
      );
      await tester.tap(find.text('Recuperar acesso'));
      await settle(tester);
      expect(find.text('Amigo secreto'), findsOneWidget);
    });

    testWidgets('a recovery link while in an event opens over it and pops', (
      tester,
    ) async {
      usePhone(tester);
      await tester.pumpWidget(
        PutsSecretoApp(repository: await joined(), inviteLinks: links.stream),
      );
      await settle(tester);

      links.add(recovery);
      await settle(tester);
      expect(find.byKey(const Key('join.access')), findsNothing);
      expect(find.text('Amigo secreto'), findsOneWidget);
      expect(find.text('Acesso recuperado.'), findsOneWidget);
    });
  });

  testWidgets('a platform without link support is ignored', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      PutsSecretoApp(
        repository: MockSecretoRepository(),
        inviteLinks: Stream.error(UnimplementedError()),
      ),
    );
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('join.code')), findsOneWidget);
  });
}
