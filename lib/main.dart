import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:kodev_ui/kodev_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'core/config/api_config.dart';
import 'core/links/join_code.dart';
import 'core/links/join_link_listener.dart';
import 'core/repository/http_secreto_repository.dart';
import 'core/updates/app_updater.dart';
import 'data/mock_secreto_repository.dart';
import 'data/secreto_repository.dart';
import 'firebase_options.dart';
import 'ui/app.dart';

/// Runs against the API at `API_BASE_URL` (default production).
///
/// - `--dart-define=API_BASE_URL=http://localhost:8787` for `wrangler dev`.
/// - `--dart-define=MOCK=true` runs on the in-memory repository instead;
///   `--dart-define=MOCK_DRAWN=true` starts it with the draw done.
/// - `--dart-define=INVITE=<code or link>` opens as if from an invite link.
///
/// Invite links, the one that started the app and the ones opened while it
/// runs, come in through [JoinLinkListener]. So do access recovery links
/// (`/j/CODE#t=TOKEN`), made by the admin panel's "Gerar novo acesso".
///
/// Firebase Analytics collects its automatic events once Firebase starts.
/// Crashlytics reports uncaught Flutter and platform errors, in release only.
///
/// [AppUpdater] updates the app outside the stores in release builds: Velopack
/// on Windows, Shorebird code push on Android, iOS and macOS.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Firebase is configured for Android, iOS and macOS only.
  if (!kIsWeb &&
      const [
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.macOS,
      ].contains(defaultTargetPlatform)) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    final crashlytics = FirebaseCrashlytics.instance;
    await crashlytics.setCrashlyticsCollectionEnabled(kReleaseMode);
    FlutterError.onError = crashlytics.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      crashlytics.recordError(error, stack, fatal: true);
      return true;
    };
  }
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
      updater: AppUpdater.forPlatform()..start(),
      repository: repository,
      inviteCode: invite.isEmpty ? null : JoinCode.fromUserInput(invite),
      inviteLinks: JoinLinkListener(config: config).links,
    ),
  );
}
