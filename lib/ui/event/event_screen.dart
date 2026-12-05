import 'package:kodev_ui/kodev_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../widgets/async_loader.dart';
import '../widgets/format.dart';
import '../widgets/kit.dart';
import '../widgets/secreto_icons.dart';

/// The event's details: date, suggested value, the draw's status and who is in.
class EventScreen extends StatelessWidget {
  const EventScreen({
    super.key,
    required this.eventId,
    required this.onOpenTab,
    this.now,
  });

  final String eventId;

  /// Opens another tab of the shell: 1 the wishlist, 2 the draw.
  final ValueChanged<int> onOpenTab;

  /// Today, for the countdown. Null is the clock's.
  final DateTime? now;

  @override
  Widget build(BuildContext context) => AsyncLoader<Me>(
    load: (repository) => repository.me(eventId),
    loadingLabel: 'Carregando o evento',
    builder: (context, me, _) =>
        _EventView(me: me, onOpenTab: onOpenTab, now: now ?? DateTime.now()),
  );
}

class _EventView extends StatelessWidget {
  const _EventView({
    required this.me,
    required this.onOpenTab,
    required this.now,
  });

  final Me me;
  final ValueChanged<int> onOpenTab;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final colors = KODevColors.of(context);
    final event = me.event;
    final date = event.eventDate;
    final value = event.suggestedValueCents;
    final countdown = switch (date == null ? null : daysUntil(date, now)) {
      null => null,
      < 0 => 'Já passou',
      0 => 'É hoje!',
      1 => 'Falta 1 dia',
      final days => 'Faltam $days dias',
    };
    return KODevPage(
      name: 'event',
      children: [
        Wrap(
          spacing: KODevSpace.space2,
          runSpacing: KODevSpace.space2,
          children: [
            KODevTag(event.code),
            event.isDrawn
                ? const KODevTag('Sorteado', tone: KODevTagTone.success)
                : const KODevTag('Aguardando sorteio'),
          ],
        ),
        const SizedBox(height: KODevSpace.space4),
        Text(event.name, style: KODevType.heading.copyWith(color: colors.ink)),
        if (countdown != null) ...[
          const SizedBox(height: KODevSpace.space1),
          Text(
            countdown,
            style: KODevType.bold.copyWith(color: colors.inkAccent),
          ),
        ],
        const SizedBox(height: KODevSpace.space6),
        InfoRow(
          icon: SecretoIcons.calendar,
          label: 'Quando',
          value: date == null ? 'Data a definir' : formatEventDate(date),
        ),
        InfoRow(
          icon: SecretoIcons.gift,
          label: 'Valor sugerido',
          value: value == null
              ? 'Sem valor definido'
              : 'Até ${formatMoney(value)}',
        ),
        const SizedBox(height: KODevSpace.space4),
        KODevCard(
          graphism: event.isDrawn
              ? const KODevKPixelSurface(from: AxisDirection.up, depth: 3)
              : null,
          onTap: () => onOpenTab(event.isDrawn ? 2 : 1),
          semanticLabel: event.isDrawn
              ? 'Ver quem você tirou'
              : 'Montar minha wishlist',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: KODevSpace.space2,
            children: [
              Text(
                event.isDrawn
                    ? 'O sorteio saiu!'
                    : 'Enquanto o sorteio não sai...',
                style: KODevType.title,
              ),
              Text(
                event.isDrawn
                    ? 'Veja quem você tirou e o que essa pessoa quer ganhar.'
                    : 'Monte sua wishlist pra facilitar a vida de quem te tirar.',
                style: KODevType.body,
              ),
            ],
          ),
        ),
        SectionHeader('${me.participants.length} participantes'),
        for (final person in me.participants)
          Padding(
            padding: const EdgeInsets.only(bottom: KODevSpace.space3),
            child: Row(
              spacing: KODevSpace.space3,
              children: [
                KODevAvatar(name: person.name, size: 32),
                Expanded(
                  child: Text(
                    person.name,
                    style: KODevType.body.copyWith(color: colors.ink),
                  ),
                ),
                if (person == me.participant)
                  const KODevTag('Você', tone: KODevTagTone.accent),
              ],
            ),
          ),
      ],
    );
  }
}
