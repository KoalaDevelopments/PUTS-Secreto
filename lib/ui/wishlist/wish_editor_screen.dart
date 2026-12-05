import 'package:kodev_ui/kodev_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../data/secreto_repository.dart';
import '../secreto_scope.dart';
import '../widgets/kit.dart';

/// Reads a purchase link: adds https:// when it was left out. Returns null for
/// empty text, and throws [FormatException] for something that isn't a link.
Uri? parseWishUrl(String input) {
  final text = input.trim();
  if (text.isEmpty) return null;
  final withScheme = text.contains('://') ? text : 'https://$text';
  final uri = Uri.tryParse(withScheme);
  final valid =
      uri != null &&
      (uri.scheme == 'http' || uri.scheme == 'https') &&
      uri.host.contains('.') &&
      !uri.host.startsWith('.') &&
      !uri.host.endsWith('.');
  if (!valid) throw const FormatException('Esse link não parece válido.');
  return uri;
}

/// Adds a wish, or edits [item]. Pops with true when it saved.
class WishEditorScreen extends StatefulWidget {
  const WishEditorScreen({super.key, required this.eventId, this.item});

  final String eventId;

  final WishlistItem? item;

  @override
  State<WishEditorScreen> createState() => _WishEditorScreenState();
}

class _WishEditorScreenState extends State<WishEditorScreen> {
  late final _text = TextEditingController(text: widget.item?.title);
  late final _url = TextEditingController(text: widget.item?.url);

  String? _textError;
  String? _urlError;
  var _busy = false;

  @override
  void dispose() {
    _text.dispose();
    _url.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final text = _text.text.trim();
    String? url;
    String? urlError;
    try {
      url = parseWishUrl(_url.text)?.toString();
    } on FormatException catch (e) {
      urlError = e.message;
    }
    setState(() {
      _textError = text.isEmpty ? 'Diz o que você quer ganhar.' : null;
      _urlError = urlError;
    });
    if (_textError != null || _urlError != null) return;

    final repository = SecretoScope.repositoryOf(context);
    final item = widget.item;
    setState(() => _busy = true);
    try {
      if (item == null) {
        await repository.addWishlistItem(widget.eventId, title: text, url: url);
      } else {
        await repository.updateWishlistItem(
          widget.eventId,
          item.id,
          title: text,
          url: url,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } on SecretoException catch (e) {
      if (mounted) showToast(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.item == null ? 'Novo desejo' : 'Editar desejo'),
    ),
    body: KODevPage(
      name: 'wish-editor',
      children: [
        TextField(
          key: const Key('wish.text'),
          controller: _text,
          enabled: !_busy,
          autofocus: widget.item == null,
          maxLength: 120,
          minLines: 1,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          decoration: secretoInputDecoration(
            context,
            label: 'O que você quer',
            hint: 'Ex.: Livro "O Hobbit", capa dura',
            error: _textError,
          ),
        ),
        const SizedBox(height: KODevSpace.space4),
        TextField(
          key: const Key('wish.url'),
          controller: _url,
          enabled: !_busy,
          keyboardType: TextInputType.url,
          autocorrect: false,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _save(),
          decoration: secretoInputDecoration(
            context,
            label: 'Link de compra (opcional)',
            hint: 'https://...',
            error: _urlError,
          ),
        ),
        const SizedBox(height: KODevSpace.space8),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: Text(_busy ? 'Salvando...' : 'Salvar'),
        ),
      ],
    ),
  );
}
