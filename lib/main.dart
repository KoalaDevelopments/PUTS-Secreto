import 'package:kodev_ui/kodev_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'data/invite_code.dart';
import 'data/mock_secreto_repository.dart';
import 'ui/app.dart';

/// Runs on the in-memory repository until the API exists.
/// `--dart-define=MOCK_DRAWN=true` starts with the draw done, and
/// `--dart-define=INVITE=<code or link>` opens as if from an invite link.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  KODevFontLicenses.register();
  const drawn = bool.fromEnvironment('MOCK_DRAWN');
  const invite = String.fromEnvironment('INVITE');
  runApp(
    PutsSecretoApp(
      repository: MockSecretoRepository(
        drawn: drawn,
        latency: const Duration(milliseconds: 400),
      ),
      inviteCode: invite.isEmpty ? null : parseInviteCode(invite),
    ),
  );
}
