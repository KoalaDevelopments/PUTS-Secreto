import 'package:flutter_test/flutter_test.dart';
import 'package:puts_secreto/core/links/join_code.dart';

void main() {
  group('JoinCode.normalize', () {
    test('uppercases and strips spaces and dashes', () {
      expect(JoinCode.normalize('abc234'), 'ABC234');
      expect(JoinCode.normalize(' abc-234 '), 'ABC234');
      expect(JoinCode.normalize('ABC 234'), 'ABC234');
    });

    test('rejects ambiguous chars and wrong length', () {
      expect(JoinCode.normalize('ABC230'), isNull); // 0
      expect(JoinCode.normalize('ABCO23'), isNull); // O
      expect(JoinCode.normalize('ABCI23'), isNull); // I
      expect(JoinCode.normalize('ABCL23'), isNull); // L
      expect(JoinCode.normalize('ABC123'), isNull); // 1
      expect(JoinCode.normalize('ABC23'), isNull);
      expect(JoinCode.normalize('ABC2345'), isNull);
      expect(JoinCode.normalize(''), isNull);
    });
  });

  group('JoinCode.fromUri', () {
    test('accepts the production join link', () {
      expect(
        JoinCode.fromUri(
          Uri.parse('https://secreto.puts.koaladevelopments.com/j/abc234'),
        ),
        'ABC234',
      );
      expect(
        JoinCode.fromUri(
          Uri.parse('https://secreto.puts.koaladevelopments.com/j/ABC234/'),
        ),
        'ABC234',
      );
    });

    test('rejects other hosts, paths and schemes', () {
      expect(JoinCode.fromUri(Uri.parse('https://evil.com/j/ABC234')), isNull);
      expect(
        JoinCode.fromUri(
          Uri.parse('https://secreto.koaladevelopments.com/j/ABC234'),
        ),
        isNull,
      );
      expect(
        JoinCode.fromUri(
          Uri.parse('https://secreto.puts.koaladevelopments.com/x/ABC234'),
        ),
        isNull,
      );
      expect(
        JoinCode.fromUri(
          Uri.parse('https://secreto.puts.koaladevelopments.com/j/ABC234/x'),
        ),
        isNull,
      );
      expect(
        JoinCode.fromUri(
          Uri.parse('ftp://secreto.puts.koaladevelopments.com/j/ABC234'),
        ),
        isNull,
      );
    });

    test('accepts extra hosts (local dev)', () {
      expect(
        JoinCode.fromUri(
          Uri.parse('http://localhost:8787/j/ABC234'),
          extraHosts: {'localhost'},
        ),
        'ABC234',
      );
    });
  });

  group('JoinCode.fromUserInput', () {
    test('accepts a bare code or a pasted link', () {
      expect(JoinCode.fromUserInput('abc234'), 'ABC234');
      expect(
        JoinCode.fromUserInput(
          'https://secreto.puts.koaladevelopments.com/j/ABC234',
        ),
        'ABC234',
      );
      expect(
        JoinCode.fromUserInput('secreto.puts.koaladevelopments.com/j/abc234'),
        'ABC234',
      );
    });

    test('rejects garbage', () {
      expect(JoinCode.fromUserInput('oi'), isNull);
      expect(JoinCode.fromUserInput('https://google.com/j/ABC234'), isNull);
    });
  });
}
