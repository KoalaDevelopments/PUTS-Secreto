import 'package:kodev_ui/kodev_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../data/secreto_repository.dart';
import '../secreto_scope.dart';
import '../widgets/async_loader.dart';
import '../widgets/kit.dart';
import '../widgets/wish_tile.dart';
import 'wish_editor_screen.dart';

/// The current participant's wishlist: add, edit and remove wishes.
class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context) => AsyncLoader<List<WishlistItem>>(
    load: (repository) => repository.wishlist(eventId),
    loadingLabel: 'Carregando sua wishlist',
    builder: (context, items, reload) =>
        _WishlistView(eventId: eventId, items: items, reload: reload),
  );
}

class _WishlistView extends StatelessWidget {
  const _WishlistView({
    required this.eventId,
    required this.items,
    required this.reload,
  });

  final String eventId;

  final List<WishlistItem> items;
  final Future<void> Function() reload;

  Future<void> _edit(BuildContext context, [WishlistItem? item]) async {
    final changed = await Navigator.of(context).push<bool>(
      KODevKPixelRoute(
        page: WishEditorScreen(eventId: eventId, item: item),
        origin: context,
      ),
    );
    if (changed ?? false) await reload();
  }

  Future<void> _remove(BuildContext context, WishlistItem item) async {
    final repository = SecretoScope.repositoryOf(context);
    final sure = await confirm(
      context,
      title: 'Remover desejo?',
      body: '"${item.title}" sai da sua wishlist.',
      action: 'Remover',
    );
    if (!sure) return;
    try {
      await repository.deleteWishlistItem(eventId, item.id);
      await reload();
    } on SecretoException catch (e) {
      if (context.mounted) showToast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = KODevColors.of(context);
    return KODevPage(
      name: 'wishlist',
      children: [
        Text(
          'Quem te tirar vê esta lista depois do sorteio. Coloque o que você quer e, '
          'se quiser, o link de onde comprar.',
          style: KODevType.body.copyWith(color: colors.inkMuted),
        ),
        const SizedBox(height: KODevSpace.space6),
        if (items.isEmpty)
          const MessageView(
            title: 'Sua wishlist está vazia',
            body: 'Sem dica, quem te tirar vai no chute. Bora ajudar?',
          ),
        for (final item in items)
          WishTile(
            item: item,
            onEdit: () => _edit(context, item),
            onRemove: () => _remove(context, item),
          ),
        const SizedBox(height: KODevSpace.space3),
        Builder(
          builder: (context) => FilledButton(
            onPressed: () => _edit(context),
            child: const Text('Adicionar desejo'),
          ),
        ),
      ],
    );
  }
}
