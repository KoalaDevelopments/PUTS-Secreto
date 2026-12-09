import 'package:flutter_test/flutter_test.dart';
import 'package:puts_secreto/core/links/invite_link.dart';

const host = 'https://secreto.puts.koaladevelopments.com';
// 43 chars, base64url, like the API's generateToken()
const token = 'Zx8_k2-Qp0aB1cD2eF3gH4iJ5kL6mN7oP8qR9sT0uVw';

void main() {
  group('InviteLink.fromUri', () {
    test('a plain invite has no token', () {
      final link = InviteLink.fromUri(Uri.parse('$host/j/abc234'))!;
      expect(link.code, 'ABC234');
      expect(link.token, isNull);
      expect(link.isRecovery, isFalse);
    });

    test('reads the token from the fragment', () {
      final link = InviteLink.fromUri(Uri.parse('$host/j/ABC234#t=$token'))!;
      expect(link.code, 'ABC234');
      expect(link.token, token);
      expect(link.isRecovery, isTrue);
    });

    test('ignores a malformed or missing token', () {
      for (final fragment in ['t=', 't=short', 'x=$token', 't=$token!', '%']) {
        final link = InviteLink.fromUri(Uri.parse('$host/j/ABC234#$fragment'));
        expect(link?.token, isNull, reason: fragment);
        expect(link?.code, 'ABC234', reason: fragment);
      }
    });

    test('ignores a token in the query (only the fragment counts)', () {
      final link = InviteLink.fromUri(Uri.parse('$host/j/ABC234?t=$token'))!;
      expect(link.token, isNull);
    });

    test('rejects other hosts even with a token', () {
      expect(
        InviteLink.fromUri(Uri.parse('https://evil.test/j/ABC234#t=$token')),
        isNull,
      );
    });

    test('equality covers the token, toString hides it', () {
      expect(
        const InviteLink('ABC234', token: token),
        const InviteLink('ABC234', token: token),
      );
      expect(
        const InviteLink('ABC234'),
        isNot(const InviteLink('ABC234', token: token)),
      );
      expect(
        const InviteLink('ABC234', token: token).toString(),
        isNot(contains(token)),
      );
    });
  });

  group('AccessToken.fromUserInput', () {
    test('accepts the recovery link, with or without scheme', () {
      for (final input in [
        '$host/j/ABC234#t=$token',
        '  secreto.puts.koaladevelopments.com/j/abc234#t=$token ',
      ]) {
        final res = AccessToken.fromUserInput(input)!;
        expect(res.token, token, reason: input);
        expect(res.code, 'ABC234', reason: input);
      }
    });

    test('accepts the bare token', () {
      final res = AccessToken.fromUserInput('  $token\n')!;
      expect(res.token, token);
      expect(res.code, isNull);
    });

    test('rejects an invite link without token and junk', () {
      for (final input in [
        '$host/j/ABC234',
        'https://evil.test/j/ABC234#t=$token',
        'ABC234',
        'abc def',
        '',
      ]) {
        expect(AccessToken.fromUserInput(input), isNull, reason: input);
      }
    });
  });
}
