import 'join_code.dart';

/// A link that opened the app: an invite (`/j/CODE`) or, with [token], an
/// access recovery link (`/j/CODE#t=TOKEN`) that the admin panel makes when it
/// reissues a participant's token.
///
/// The token travels in the URL fragment, which browsers never send to the
/// server, so it stays out of the Worker's request logs.
class InviteLink {
  const InviteLink(this.code, {this.token});

  /// The event code, normalized (see [JoinCode]).
  final String code;

  /// The participant token, for recovering access. Null for a plain invite.
  final String? token;

  bool get isRecovery => token != null;

  /// Parses a join link from [JoinCode.fromUri]'s hosts. A malformed `#t=`
  /// is ignored, leaving a plain invite.
  static InviteLink? fromUri(Uri uri, {Set<String> extraHosts = const {}}) {
    final code = JoinCode.fromUri(uri, extraHosts: extraHosts);
    if (code == null) return null;
    return InviteLink(code, token: AccessToken.fromFragment(uri.fragment));
  }

  @override
  bool operator ==(Object other) =>
      other is InviteLink && other.code == code && other.token == token;

  @override
  int get hashCode => Object.hash(code, token);

  // never print the token: this can end up in logs or crash reports
  @override
  String toString() => 'InviteLink($code${isRecovery ? ', token: ***' : ''})';
}

/// Participant tokens: base64url without padding (43 chars from 32 random
/// bytes, API contract v1). The bounds are loose so a longer token from a
/// future API still passes; the server has the final say.
abstract final class AccessToken {
  static final RegExp _valid = RegExp(r'^[A-Za-z0-9_-]{32,128}$');

  static String? normalize(String input) {
    final trimmed = input.trim();
    return _valid.hasMatch(trimmed) ? trimmed : null;
  }

  /// `t=TOKEN` in a URL fragment.
  static String? fromFragment(String fragment) {
    if (fragment.isEmpty) return null;
    final Map<String, String> params;
    try {
      params = Uri.splitQueryString(fragment);
    } on FormatException {
      return null;
    }
    final raw = params['t'];
    return raw == null ? null : normalize(raw);
  }

  /// What a participant pastes in "Recuperar acesso": the recovery link or
  /// the bare token. [code] is the link's event code, null for a bare token.
  static ({String token, String? code})? fromUserInput(
    String input, {
    Set<String> extraHosts = const {},
  }) {
    final trimmed = input.trim();
    if (trimmed.contains('/')) {
      final uri = Uri.tryParse(
        trimmed.contains('://') ? trimmed : 'https://$trimmed',
      );
      if (uri == null) return null;
      final link = InviteLink.fromUri(uri, extraHosts: extraHosts);
      final token = link?.token;
      return token == null ? null : (token: token, code: link!.code);
    }
    final token = normalize(trimmed);
    return token == null ? null : (token: token, code: null);
  }
}
