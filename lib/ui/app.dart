import 'package:kodev_ui/kodev_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../data/secreto_repository.dart';
import 'event/event_shell.dart';
import 'join/join_screen.dart';
import 'secreto_scope.dart';
import 'widgets/kit.dart';

/// The app: the KODev theme, dark first, and the join flow or the event,
/// depending on whether this device has joined one.
class PutsSecretoApp extends StatefulWidget {
  const PutsSecretoApp({super.key, required this.repository, this.inviteCode});

  final SecretoRepository repository;

  /// A code that came in an invite link, to skip typing it.
  final String? inviteCode;

  @override
  State<PutsSecretoApp> createState() => _PutsSecretoAppState();
}

class _PutsSecretoAppState extends State<PutsSecretoApp> {
  late final _session = SessionController(widget.repository)..restore();

  @override
  void dispose() {
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SecretoScope(
    session: _session,
    child: MaterialApp(
      title: 'PUTS Secreto',
      debugShowCheckedModeBanner: false,
      theme: KODevTheme.light,
      darkTheme: KODevTheme.dark,
      themeMode: ThemeMode.dark,
      home: ListenableBuilder(
        listenable: _session,
        builder: (context, _) {
          if (!_session.restored) return const Scaffold(body: LoadingView());
          final event = _session.event;
          return KODevKPixelSwitcher(
            index: event == null ? 0 : 1,
            child: event == null
                ? JoinScreen(initialCode: widget.inviteCode)
                : EventShell(key: ValueKey(event.id), event: event),
          );
        },
      ),
    ),
  );
}
