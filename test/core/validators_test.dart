import 'package:flutter_test/flutter_test.dart';
import 'package:puts_secreto/core/rules/validators.dart';

void main() {
  group('validateName', () {
    test('requires 1..40 chars after trim', () {
      expect(SecretoRules.validateName(null), isNotNull);
      expect(SecretoRules.validateName('   '), isNotNull);
      expect(SecretoRules.validateName(' Ana '), isNull);
      expect(SecretoRules.validateName('a' * 40), isNull);
      expect(SecretoRules.validateName('a' * 41), isNotNull);
    });
  });

  group('wishlist', () {
    test('title 1..120', () {
      expect(SecretoRules.validateWishlistTitle(''), isNotNull);
      expect(SecretoRules.validateWishlistTitle('Livro'), isNull);
      expect(SecretoRules.validateWishlistTitle('a' * 121), isNotNull);
    });

    test('url is optional and must be http(s)', () {
      expect(SecretoRules.validateWishlistUrl(null), isNull);
      expect(SecretoRules.validateWishlistUrl('  '), isNull);
      expect(SecretoRules.validateWishlistUrl('https://a.com/x'), isNull);
      expect(SecretoRules.validateWishlistUrl('amazon.com.br/x'), isNull);
      expect(
        SecretoRules.validateWishlistUrl('javascript:alert(1)'),
        isNotNull,
      );
      expect(SecretoRules.validateWishlistUrl('ftp://a.com'), isNotNull);
      expect(SecretoRules.validateWishlistUrl('nada'), isNotNull);
      expect(
        SecretoRules.validateWishlistUrl('https://a.com/${'x' * 2048}'),
        isNotNull,
      );
    });

    test('normalizeUrl adds https', () {
      expect(
        SecretoRules.normalizeUrl('amazon.com.br/x'),
        'https://amazon.com.br/x',
      );
      expect(SecretoRules.normalizeUrl('http://a.com'), 'http://a.com');
      expect(SecretoRules.normalizeUrl(''), isNull);
    });

    test('max 30 items', () {
      expect(SecretoRules.canAddWishlistItem(29), isTrue);
      expect(SecretoRules.canAddWishlistItem(30), isFalse);
    });
  });

  test('formatBrl', () {
    expect(formatBrl(0), r'R$ 0,00');
    expect(formatBrl(5), r'R$ 0,05');
    expect(formatBrl(5000), r'R$ 50,00');
    expect(formatBrl(123456), r'R$ 1.234,56');
    expect(formatBrl(100000000), r'R$ 1.000.000,00');
  });
}
