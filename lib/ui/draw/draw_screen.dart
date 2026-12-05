import 'package:kodev_ui/kodev_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../widgets/async_loader.dart';
import '../widgets/format.dart';
import '../widgets/kit.dart';
import '../widgets/wish_tile.dart';

typedef _DrawData = ({SecretEvent event, DrawMatch? match});

/// Who the current participant drew, and that person's wishlist. Before the
/// draw, says when to come back.
class DrawScreen extends StatelessWidget {
  const DrawScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context) => AsyncLoader<_DrawData>(
    load: (repository) async {
      final (me, match) = await (
        repository.me(eventId),
        repository.match(eventId),
      ).wait;
      return (event: me.event, match: match);
    },
    loadingLabel: 'Conferindo o sorteio',
    builder: (context, data, _) => switch (data.match) {
      null => KODevPage(
        name: 'draw-waiting',
        children: [
          const SizedBox(height: KODevSpace.space12),
          MessageView(
            title: 'O sorteio ainda não saiu',
            body:
                'Quando quem organiza sortear, quem você tirou aparece aqui. '
                '${_when(data.event)}Puxe pra atualizar.',
          ),
        ],
      ),
      final match => _Reveal(event: data.event, match: match),
    },
  );
}

/// The name stays hidden until a tap, so nobody sees it over a shoulder.
class _Reveal extends StatefulWidget {
  const _Reveal({required this.event, required this.match});

  final SecretEvent event;
  final DrawMatch match;

  @override
  State<_Reveal> createState() => _RevealState();
}

class _RevealState extends State<_Reveal> {
  // Kept for the app's lifetime, so switching tabs doesn't hide it again.
  static var _revealed = false;

  @override
  Widget build(BuildContext context) {
    final colors = KODevColors.of(context);
    final recipient = widget.match.receiver;
    final wishlist = widget.match.wishlist;
    final value = widget.event.suggestedValueCents;
    return KODevPage(
      name: 'draw',
      children: [
        KODevKPixelSwitcher(
          index: _revealed ? 1 : 0,
          child: _revealed
              ? Column(
                  key: const Key('draw.revealed'),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: KODevSpace.space4,
                  children: [
                    Text(
                      'VOCÊ TIROU',
                      style: KODevType.caption.copyWith(color: colors.inkMuted),
                    ),
                    Row(
                      spacing: KODevSpace.space4,
                      children: [
                        KODevAvatar(
                          name: recipient.name,
                          size: 96,
                          graphism: true,
                        ),
                        Expanded(
                          child: Text(
                            recipient.name,
                            style: KODevType.headingSmall.copyWith(
                              color: colors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (value != null)
                      Text(
                        'Valor sugerido: até ${formatMoney(value)}',
                        style: KODevType.body.copyWith(color: colors.inkMuted),
                      ),
                  ],
                )
              : KODevCard(
                  graphism: const KODevKPixelSurface(
                    from: AxisDirection.down,
                    depth: 3,
                  ),
                  onTap: () => setState(() => _revealed = true),
                  semanticLabel: 'Revelar quem você tirou',
                  child: const SizedBox(
                    width: double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: KODevSpace.space2,
                      children: [
                        Text('O sorteio saiu!', style: KODevType.headingSmall),
                        Text(
                          'Confere se ninguém tá olhando e toca pra revelar.',
                          style: KODevType.body,
                        ),
                        SizedBox(height: KODevSpace.space6),
                      ],
                    ),
                  ),
                ),
        ),
        if (_revealed) ...[
          SectionHeader('Wishlist de ${recipient.name.split(' ').first}'),
          if (wishlist.isEmpty)
            const MessageView(
              title: 'Nada na wishlist ainda',
              body: 'Essa pessoa ainda não pediu nada. Puxe pra atualizar mais tarde.',
            ),
          for (final item in wishlist) WishTile(item: item),
        ],
      ],
    );
  }
}

String _when(SecretEvent event) => switch (event.eventDate) {
  final date? => 'A troca é ${formatEventDate(date)}. ',
  null => '',
};
