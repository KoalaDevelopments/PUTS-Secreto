import 'package:flutter_test/flutter_test.dart';
import 'package:puts_secreto/ui/widgets/format.dart';
import 'package:puts_secreto/ui/wishlist/wish_editor_screen.dart';

void main() {
  test('formatEventDate writes the weekday, day and month', () {
    expect(formatEventDate(DateTime(2026, 12, 23)), 'quarta, 23 de dezembro');
    expect(formatEventDate(DateTime(2026, 12, 25)), 'sexta, 25 de dezembro');
  });

  test('formatMoney writes reais in pt-BR', () {
    expect(formatMoney(10000), r'R$ 100');
    expect(formatMoney(4990), r'R$ 49,90');
    expect(formatMoney(150000), r'R$ 1.500');
  });

  test('daysUntil counts calendar days', () {
    expect(
      daysUntil(DateTime(2026, 12, 23, 20), DateTime(2026, 12, 5, 23)),
      18,
    );
    expect(daysUntil(DateTime(2026, 12, 5, 1), DateTime(2026, 12, 5, 23)), 0);
  });

  test('parseWishUrl adds https and rejects what is not a link', () {
    expect(parseWishUrl(''), isNull);
    expect(
      parseWishUrl('amazon.com.br/x'),
      Uri.parse('https://amazon.com.br/x'),
    );
    expect(parseWishUrl('http://loja.com'), Uri.parse('http://loja.com'));
    expect(() => parseWishUrl('não sei'), throwsFormatException);
    expect(() => parseWishUrl('ftp://loja.com'), throwsFormatException);
  });
}
