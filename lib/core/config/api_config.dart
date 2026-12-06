/// API configuration.
///
/// Override at build time:
/// `flutter run --dart-define=API_BASE_URL=http://localhost:8787`
///
/// On the web the app is served by the API Worker itself (under `/app/`), so
/// without an override it calls the origin it was loaded from: same origin,
/// no CORS, and `wrangler dev` or a preview URL talk to their own API.
class ApiConfig {
  const ApiConfig({
    required this.baseUrl,
    this.timeout = const Duration(seconds: 15),
  });

  factory ApiConfig.fromEnvironment() => ApiConfig(
    baseUrl: Uri.parse(
      const bool.hasEnvironment('API_BASE_URL')
          ? const String.fromEnvironment('API_BASE_URL')
          : _isWeb
          ? Uri.base.origin
          : defaultBaseUrl,
    ),
  );

  static const bool _isWeb = bool.fromEnvironment('dart.library.js_interop');

  static const String defaultBaseUrl =
      'https://secreto.puts.koaladevelopments.com';

  /// Hosts accepted as join links (Universal Links / App Links).
  static const Set<String> joinLinkHosts = {
    'secreto.puts.koaladevelopments.com',
  };

  final Uri baseUrl;
  final Duration timeout;

  Uri resolve(String path) {
    final base = baseUrl.toString().replaceAll(RegExp(r'/+$'), '');
    return Uri.parse('$base$path');
  }
}
