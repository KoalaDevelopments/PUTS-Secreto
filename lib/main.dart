import 'package:app_links/app_links.dart';
import 'package:kodev_ui/kodev_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'core/config/api_config.dart';
import 'core/links/join_code.dart';
import 'core/repository/http_secreto_repository.dart';
import 'data/invite_code.dart';
import 'data/mock_secreto_repository.dart';
import 'data/secreto_repository.dart';
import 'ui/app.dart';

/// Runs against the API at `API_BASE_URL` (default production).
///
/// - `--dart-define=API_BASE_URL=http://localhost:8787` for `wrangler dev`.
/// - `--dart-define=MOCK=true` runs on the in-memory repository instead;
///   `--dart-define=MOCK_DRAWN=true` starts it with the draw done.
/// - `--dart-define=INVITE=<code or link>` opens as if from an invite link.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  KODevFontLicenses.register();

  const mock = bool.fromEnvironment('MOCK');
  const drawn = bool.fromEnvironment('MOCK_DRAWN');
  const invite = String.fromEnvironment('INVITE');

  final config = ApiConfig.fromEnvironment();
  final SecretoRepository repository = mock
      ? MockSecretoRepository(
          drawn: drawn,
          latency: const Duration(milliseconds: 400),
        )
      : HttpSecretoRepository.create(config: config);

  runApp(
    PutsSecretoApp(
      repository: repository,
      inviteCode: invite.isNotEmpty
          ? parseInviteCode(invite)
          : await _launchJoinCode(config),
    ),
  );
}

/// The code from the Universal Link / App Link that cold-started the app,
/// if any.
Future<String?> _launchJoinCode(ApiConfig config) async {
  try {
    final uri = await AppLinks().getInitialLink();
    if (uri == null) return null;
    return JoinCode.fromUri(uri, extraHosts: {config.baseUrl.host});
  } on Object {
    // No platform implementation (tests, unsupported desktop): no link.
    return null;
  }
}
