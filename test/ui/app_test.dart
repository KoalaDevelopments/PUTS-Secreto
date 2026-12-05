import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:puts_secreto/data/mock_secreto_repository.dart';
import 'package:puts_secreto/ui/app.dart';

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
  await repository.joinEvent(code: 'NATAL6', name: 'Koala');
  if (drawn) repository.simulateDraw();
  return repository;
}

void main() {
  testWidgets('joins with a code and a name', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      PutsSecretoApp(repository: MockSecretoRepository()),
    );
    await settle(tester);

    await tester.enterText(find.byKey(const Key('join.code')), 'errado');
    await tapOn(tester, find.text('Continuar'));
    await settle(tester);
    expect(
      find.text('Não achamos nenhum amigo secreto com esse código.'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const Key('join.code')),
      'https://secreto.puts.koaladevelopments.com/j/natal6',
    );
    await tapOn(tester, find.text('Continuar'));
    await settle(tester);
    expect(find.text('Natal da Firma'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('join.name')), 'Bruno');
    await tapOn(tester, find.text('Entrar no amigo secreto'));
    await settle(tester);
    expect(find.textContaining('Já tem alguém com esse nome'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('join.name')), 'Koala');
    await tapOn(tester, find.text('Entrar no amigo secreto'));
    await settle(tester);
    expect(find.text('Amigo secreto'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Koala'), 200);
    expect(find.text('Koala'), findsOneWidget);
    expect(find.text('4 participantes'), findsOneWidget);
  });

  testWidgets('opens on the join step for an invite link code', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      PutsSecretoApp(repository: MockSecretoRepository(), inviteCode: 'NATAL6'),
    );
    await settle(tester);
    expect(find.text('Natal da Firma'), findsOneWidget);
    expect(find.byKey(const Key('join.name')), findsOneWidget);
  });

  testWidgets('adds a wish to the wishlist', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(PutsSecretoApp(repository: await joined()));
    await settle(tester);

    await tapOn(tester, find.text('Wishlist'));
    await settle(tester);
    expect(find.text('Sua wishlist está vazia'), findsOneWidget);

    await tapOn(tester, find.text('Adicionar desejo'));
    await settle(tester);
    await tapOn(tester, find.text('Salvar'));
    await tester.pump();
    expect(find.text('Diz o que você quer ganhar.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('wish.text')),
      'Fone bluetooth',
    );
    await tester.enterText(
      find.byKey(const Key('wish.url')),
      'loja.com.br/fone',
    );
    await tapOn(tester, find.text('Salvar'));
    await settle(tester);

    expect(find.text('Fone bluetooth'), findsOneWidget);
    expect(find.text('loja.com.br'), findsOneWidget);
  });

  testWidgets('waits for the draw, then reveals who was drawn', (tester) async {
    usePhone(tester);
    final repository = await joined();
    await tester.pumpWidget(PutsSecretoApp(repository: repository));
    await settle(tester);

    await tapOn(tester, find.text('Sorteio'));
    await settle(tester);
    expect(find.text('O sorteio ainda não saiu'), findsOneWidget);

    repository.simulateDraw();
    await tester.fling(
      find.text('O sorteio ainda não saiu'),
      const Offset(0, 400),
      1000,
    );
    await settle(tester);
    expect(find.text('Ana Paula'), findsNothing);

    await tapOn(tester, find.text('O sorteio saiu!'));
    await settle(tester);
    expect(find.text('Ana Paula'), findsOneWidget);
    expect(find.text('Livro "O Hobbit", capa dura'), findsOneWidget);
    expect(find.text('Caneca térmica preta'), findsOneWidget);
  });
}
