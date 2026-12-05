/// Client-side mirrors of the API v1 validation rules, so the UI can show
/// errors before a round trip. The server stays the source of truth.
abstract final class SecretoRules {
  static const int nameMaxLength = 40;
  static const int wishlistTitleMaxLength = 120;
  static const int wishlistUrlMaxLength = 2048;
  static const int wishlistMaxItems = 30;
  static const int minParticipantsForDraw = 3;

  /// Returns an error message (PT-BR) or null when valid.
  static String? validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Informe seu nome.';
    if (name.length > nameMaxLength) {
      return 'Use no máximo $nameMaxLength caracteres.';
    }
    return null;
  }

  static String? validateWishlistTitle(String? value) {
    final title = value?.trim() ?? '';
    if (title.isEmpty) return 'Descreva o presente.';
    if (title.length > wishlistTitleMaxLength) {
      return 'Use no máximo $wishlistTitleMaxLength caracteres.';
    }
    return null;
  }

  /// Empty is valid (link is optional).
  static String? validateWishlistUrl(String? value) {
    final raw = value?.trim() ?? '';
    if (raw.isEmpty) return null;
    if (raw.length > wishlistUrlMaxLength) return 'Link muito longo.';
    if (normalizeUrl(raw) == null) return 'Link inválido.';
    return null;
  }

  /// Adds `https://` when the user pastes "amazon.com.br/x". Returns null for
  /// empty input or anything that isn't an http(s) URL with a host.
  static String? normalizeUrl(String? value) {
    final raw = value?.trim() ?? '';
    if (raw.isEmpty) return null;
    final withScheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.\-]*://').hasMatch(raw)
        ? raw
        : 'https://$raw';
    final uri = Uri.tryParse(withScheme);
    if (uri == null) return null;
    if (uri.scheme != 'http' && uri.scheme != 'https') return null;
    if (uri.host.isEmpty || !uri.host.contains('.')) return null;
    if (withScheme.length > wishlistUrlMaxLength) return null;
    return withScheme;
  }

  static bool canAddWishlistItem(int currentCount) =>
      currentCount < wishlistMaxItems;
}

/// Formats cents in BRL without pulling `intl`: 5000 -> "R$ 50,00",
/// 123456 -> "R$ 1.234,56".
String formatBrl(int cents) {
  final negative = cents < 0;
  final abs = cents.abs();
  final reais = (abs ~/ 100).toString();
  final centavos = (abs % 100).toString().padLeft(2, '0');
  final buffer = StringBuffer();
  for (var i = 0; i < reais.length; i++) {
    if (i > 0 && (reais.length - i) % 3 == 0) buffer.write('.');
    buffer.write(reais[i]);
  }
  return '${negative ? '-' : ''}R\$ $buffer,$centavos';
}
