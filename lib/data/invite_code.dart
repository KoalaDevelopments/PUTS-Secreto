/// Reads an invite code from what the person typed or pasted: the code alone,
/// or an invite link such as `https://secreto.puts.koaladevelopments.com/j/ABC234`
/// (the contract's `joinUrl`), or one with `?code=ABC234`.
///
/// Returns the code in capitals without spaces, or null when there is none.
String? parseInviteCode(String input) {
  final text = input.trim();
  if (text.isEmpty) return null;

  final uri = Uri.tryParse(text);
  if (uri != null && uri.hasScheme) {
    final query = uri.queryParameters['code'];
    if (query != null && query.trim().isNotEmpty) return _clean(query);
    // custom schemes put the first segment in the host: putssecreto://j/X
    final segments = [
      if (uri.host.isNotEmpty && !uri.host.contains('.')) uri.host,
      ...uri.pathSegments.where((s) => s.isNotEmpty),
    ];
    final marker = segments.indexWhere((s) => s == 'j' || s == 'join');
    if (marker >= 0 && marker + 1 < segments.length) {
      return _clean(segments[marker + 1]);
    }
    return null;
  }
  return _clean(text);
}

String? _clean(String code) {
  final cleaned = code.replaceAll(RegExp(r'\s+'), '').toUpperCase();
  return RegExp(r'^[A-Z0-9]{4,12}$').hasMatch(cleaned) ? cleaned : null;
}
