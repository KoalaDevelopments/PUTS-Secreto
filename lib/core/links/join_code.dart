import '../config/api_config.dart';

/// Event join codes: 6 chars from A-Z and 2-9 without ambiguous characters
/// (0/O, 1/I/L). Case-insensitive on input (API contract v1).
abstract final class JoinCode {
  static const int length = 6;
  static const String alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

  static final RegExp _valid = RegExp('^[$alphabet]{$length}\$');

  /// Uppercases and strips spaces and dashes (people paste "abc-234" or
  /// "ABC 234"). Returns null when the result isn't a valid code.
  static String? normalize(String input) {
    final cleaned = input.toUpperCase().replaceAll(RegExp(r'[\s\-]'), '');
    return _valid.hasMatch(cleaned) ? cleaned : null;
  }

  static bool isValid(String input) => normalize(input) != null;

  /// Extracts the code from a join link `https://<host>/j/<CODE>`.
  /// Accepts only [ApiConfig.joinLinkHosts] plus [extraHosts] (e.g. the dev
  /// base URL host), so random links can't trigger a join flow.
  static String? fromUri(Uri uri, {Set<String> extraHosts = const {}}) {
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'https' && scheme != 'http') return null;
    final host = uri.host.toLowerCase();
    if (!ApiConfig.joinLinkHosts.contains(host) && !extraHosts.contains(host)) {
      return null;
    }
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    if (segments.length != 2 || segments.first != 'j') return null;
    return normalize(segments[1]);
  }

  /// Accepts what a user types or pastes in the "código" field: a bare code
  /// or a full join link.
  static String? fromUserInput(
    String input, {
    Set<String> extraHosts = const {},
  }) {
    final trimmed = input.trim();
    if (trimmed.contains('/')) {
      final uri = Uri.tryParse(
        trimmed.contains('://') ? trimmed : 'https://$trimmed',
      );
      return uri == null ? null : fromUri(uri, extraHosts: extraHosts);
    }
    return normalize(trimmed);
  }
}
