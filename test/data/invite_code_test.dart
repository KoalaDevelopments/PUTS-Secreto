import 'package:flutter_test/flutter_test.dart';
import 'package:puts_secreto/data/invite_code.dart';

void main() {
  group('parseInviteCode', () {
    test('reads a typed code, in capitals and without spaces', () {
      expect(parseInviteCode(' natal 26 '), 'NATAL26');
    });

    test('reads the code from invite links', () {
      expect(
        parseInviteCode('https://secreto.puts.koaladevelopments.com/j/abc234'),
        'ABC234',
      );
      expect(
        parseInviteCode('https://puts.example.com/join/natal26'),
        'NATAL26',
      );
      expect(parseInviteCode('putssecreto://join/NATAL26'), 'NATAL26');
      expect(
        parseInviteCode('https://puts.example.com/?code=natal26'),
        'NATAL26',
      );
    });

    test('rejects empty text, links without a code and odd characters', () {
      expect(parseInviteCode(''), isNull);
      expect(parseInviteCode('https://puts.example.com/'), isNull);
      expect(parseInviteCode('ab'), isNull);
      expect(parseInviteCode('natal!26'), isNull);
    });
  });
}
