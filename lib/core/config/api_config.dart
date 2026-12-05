/// API configuration.
///
/// Override at build time:
/// `flutter run --dart-define=API_BASE_URL=http://localhost:8787`
class ApiConfig {
  const ApiConfig({
    required this.baseUrl,
    this.timeout = const Duration(seconds: 15),
  });

  factory ApiConfig.fromEnvironment() => ApiConfig(
    baseUrl: Uri.parse(
      const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: defaultBaseUrl,
      ),
    ),
  );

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
