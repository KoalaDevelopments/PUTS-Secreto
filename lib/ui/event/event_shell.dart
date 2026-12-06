import 'package:kodev_ui/kodev_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../draw/draw_screen.dart';
import '../secreto_scope.dart';
import '../widgets/kit.dart';
import '../widgets/secreto_icons.dart';
import '../widgets/update_button.dart';
import '../wishlist/wishlist_screen.dart';
import 'event_screen.dart';

const _tabs = [
  (label: 'Evento', title: 'Amigo secreto', icon: SecretoIcons.calendar),
  (label: 'Wishlist', title: 'Minha wishlist', icon: SecretoIcons.list),
  (label: 'Sorteio', title: 'Quem eu tirei', icon: SecretoIcons.gift),
];

/// The event, once joined: three tabs in the bottom bar on phones and in the
/// top bar from tablets up, as in the KODevUI example.
class EventShell extends StatefulWidget {
  const EventShell({super.key, required this.event});

  /// The event as it was when the app opened; each tab loads it fresh.
  final SecretEvent event;

  @override
  State<EventShell> createState() => _EventShellState();
}

class _EventShellState extends State<EventShell> {
  var _tab = 0;

  void _select(int tab) => setState(() => _tab = tab);

  Future<void> _leave() async {
    final session = SecretoScope.of(context);
    final sure = await confirm(
      context,
      title: 'Sair deste aparelho?',
      body:
          'Você continua no amigo secreto, mas este aparelho perde o acesso à sua '
          'wishlist e a quem você tirou. Pra voltar, fale com quem organiza.',
      action: 'Sair',
    );
    if (sure) await session.leave();
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= KODevGrid.tabletWidth;
    final screen = switch (_tab) {
      0 => EventScreen(eventId: widget.event.id, onOpenTab: _select),
      1 => WishlistScreen(eventId: widget.event.id),
      _ => DrawScreen(eventId: widget.event.id),
    };
    Widget tab(int index) => KODevNavTab(
      label: _tabs[index].label,
      icon: _tabs[index].icon,
      selected: index == _tab,
      onTap: () => _select(index),
    );
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 56,
        titleSpacing: KODevSpace.space1,
        leading: const Center(child: KODevKoalita(size: 34, decorative: true)),
        title: Text(_tabs[_tab].title, overflow: TextOverflow.ellipsis),
        actions: [
          const UpdateButton(),
          if (wide)
            for (var index = 0; index < _tabs.length; index++)
              SizedBox(width: 104, child: tab(index)),
          IconButton(
            tooltip: 'Sair deste aparelho',
            onPressed: _leave,
            icon: const KODevIcon(SecretoIcons.exit),
          ),
          const SizedBox(width: KODevSpace.space1),
        ],
      ),
      body: KODevKPixelSwitcher(index: _tab, child: screen),
      bottomNavigationBar: wide
          ? null
          : KODevBottomNav(
              tabs: [
                for (var index = 0; index < _tabs.length; index++) tab(index),
              ],
            ),
    );
  }
}
