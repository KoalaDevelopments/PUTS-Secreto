import 'dart:async';

import 'package:kodev_ui/kodev_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../core/updates/app_updater.dart';
import '../data/secreto_repository.dart';
import 'event/event_shell.dart';
import 'join/join_screen.dart';
import 'secreto_scope.dart';
import 'widgets/kit.dart';
import 'widgets/update_button.dart';

/// The app: the KODev theme, dark first, and the join flow or the event,
/// depending on whether this device has joined one.
class PutsSecretoApp extends StatefulWidget {
  const PutsSecretoApp({
    super.key,
    required this.repository,
    this.inviteCode,
    this.inviteCodes,
    this.updater,
  });

  final SecretoRepository repository;

  /// A code that came in the invite link that opened the app, to skip typing
  /// it.
  final String? inviteCode;

  /// Codes from invite links opened while the app runs, such as
  /// `JoinLinkListener.codes`.
  final Stream<String>? inviteCodes;

  /// Updates outside the stores, shown as the update button. Null shows none.
  final AppUpdater? updater;

  @override
  State<PutsSecretoApp> createState() => _PutsSecretoAppState();
}

class _PutsSecretoAppState extends State<PutsSecretoApp> {
  late final _session = SessionController(widget.repository)..restore();
  final _navigator = GlobalKey<NavigatorState>();
  final _messenger = GlobalKey<ScaffoldMessengerState>();

  /// The latest invite code for the join screen, before joining.
  late String? _pendingCode = widget.inviteCode;
  StreamSubscription<String>? _links;

  @override
  void initState() {
    super.initState();
    _links = widget.inviteCodes?.listen(
      _onInvite,
      // no link support on this platform (tests, some desktops): no links
      onError: (Object _) {},
    );
  }

  @override
  void dispose() {
    _links?.cancel();
    _session.dispose();
    super.dispose();
  }

  void _onInvite(String code) {
    final event = _session.event;
    if (!_session.restored || event == null) {
      // the join screen at home picks it up
      setState(() => _pendingCode = code);
    } else if (event.code == code) {
      _messenger.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Você já está nesse amigo secreto.')),
        );
    } else {
      // another event: join it over the current one, which stays on this
      // device
      _navigator.currentState?.push(
        KODevKPixelRoute(page: JoinScreen(initialCode: code)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = SecretoScope(
      session: _session,
      child: MaterialApp(
        title: 'PUTS Secreto',
        debugShowCheckedModeBanner: false,
        navigatorKey: _navigator,
        scaffoldMessengerKey: _messenger,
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
                  ? JoinScreen(
                      key: ValueKey(_pendingCode),
                      initialCode: _pendingCode,
                    )
                  : EventShell(key: ValueKey(event.id), event: event),
            );
          },
        ),
      ),
    );
    final updater = widget.updater;
    return updater == null ? app : AppUpdateScope(updater: updater, child: app);
  }
}
