import 'package:kodev_ui/kodev_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models.dart';
import 'kit.dart';
import 'secreto_icons.dart';

/// Opens a purchase link in the browser, with a Toast when it can't.
Future<void> openWishLink(BuildContext context, Uri url) async {
  final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
  if (!opened && context.mounted) {
    showToast(context, 'Não deu pra abrir o link.');
  }
}

/// One wish as a card: its text and the shop's address.
///
/// With [onEdit] and [onRemove] it is the owner's wish, with buttons for both.
/// Without them it is a friend's: the whole card opens the purchase link.
class WishTile extends StatelessWidget {
  const WishTile({super.key, required this.item, this.onEdit, this.onRemove});

  final WishlistItem item;
  final VoidCallback? onEdit;
  final VoidCallback? onRemove;

  bool get _owned => onEdit != null || onRemove != null;

  @override
  Widget build(BuildContext context) {
    final colors = KODevColors.of(context);
    final url = switch (item.url) {
      final link? => Uri.tryParse(link),
      null => null,
    };
    final content = Row(
      spacing: KODevSpace.space2,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: KODevSpace.space1,
            children: [
              Text(
                item.title,
                style: KODevType.bold.copyWith(color: colors.ink),
              ),
              if (url != null)
                Row(
                  spacing: KODevSpace.space1,
                  children: [
                    KODevIcon(SecretoIcons.external, color: colors.link),
                    Flexible(
                      child: Text(
                        url.host.isEmpty
                            ? url.toString()
                            : url.host.replaceFirst(RegExp('^www\\.'), ''),
                        overflow: TextOverflow.ellipsis,
                        style: KODevType.caption.copyWith(color: colors.link),
                      ),
                    ),
                  ],
                )
              else
                Text(
                  'SEM LINK',
                  style: KODevType.caption.copyWith(color: colors.inkMuted),
                ),
            ],
          ),
        ),
        if (onEdit case final onEdit?)
          IconButton(
            tooltip: 'Editar',
            onPressed: onEdit,
            icon: const KODevIcon(SecretoIcons.pencil),
          ),
        if (onRemove case final onRemove?)
          IconButton(
            tooltip: 'Remover',
            onPressed: onRemove,
            icon: KODevIcon(SecretoIcons.trash, color: colors.danger),
          ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: KODevSpace.space3),
      child: KODevCard(
        onTap: !_owned && url != null ? () => openWishLink(context, url) : null,
        semanticLabel: !_owned && url != null
            ? '${item.title}, abrir link de compra'
            : null,
        child: content,
      ),
    );
  }
}
