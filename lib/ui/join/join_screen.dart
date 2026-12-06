import 'package:kodev_ui/kodev_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/links/join_code.dart';
import '../../data/models.dart';
import '../../data/secreto_repository.dart';
import '../secreto_scope.dart';
import '../widgets/format.dart';
import '../widgets/kit.dart';
import '../widgets/update_button.dart';

/// Joining an event in two steps: the invite code (or link), then a name.
///
/// Pushed over the event shell, for an invite to another event, it shows a
/// close button and pops once joined.
class JoinScreen extends StatefulWidget {
  const JoinScreen({super.key, this.initialCode});

  /// A code from an invite link: the screen looks it up right away.
  final String? initialCode;

  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<JoinScreen> {
  late final _code = TextEditingController(text: widget.initialCode);
  final _name = TextEditingController();

  SecretEvent? _event;
  String? _error;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialCode != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _findEvent());
    }
  }

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() task) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await task();
    } on SecretoException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Algo deu errado. Tenta de novo.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _findEvent() async {
    final code = JoinCode.fromUserInput(_code.text);
    if (code == null) {
      setState(
        () => _error = 'Cole o link do convite ou digite o código de 6 letras.',
      );
      return;
    }
    final repository = SecretoScope.repositoryOf(context);
    await _run(() async {
      final event = await repository.previewEvent(code);
      if (mounted) setState(() => _event = event);
    });
  }

  Future<void> _join() async {
    final event = _event;
    final name = _name.text.trim();
    if (event == null) return;
    if (name.length < 2) {
      setState(
        () => _error = 'Escreve seu nome, do jeito que a galera te conhece.',
      );
      return;
    }
    final session = SecretoScope.of(context);
    final navigator = Navigator.of(context);
    await _run(() => session.join(code: event.code, name: name));
    if (session.event?.id == event.id && navigator.canPop()) navigator.pop();
  }

  void _back() => setState(() {
    _event = null;
    _error = null;
  });

  @override
  Widget build(BuildContext context) {
    final colors = KODevColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final event = _event;
    final pushed = ModalRoute.of(context)?.canPop ?? false;
    return Scaffold(
      appBar: pushed
          ? AppBar(
              title: const Text('Novo convite'),
              actions: const [UpdateButton()],
            )
          : null,
      body: SafeArea(
        child: KODevPage(
          name: 'join',
          children: [
            const SizedBox(height: KODevSpace.space6),
            // pushed, the app bar has the place for the update button
            Row(
              children: [
                const KODevKoalita(size: 64, decorative: true),
                const Spacer(),
                if (!pushed) const UpdateButton(),
              ],
            ),
            const SizedBox(height: KODevSpace.space8),
            KODevHighlight(
              const ['PUTS', 'Secreto'],
              size: KODevHighlightSize.heading,
              tone: dark
                  ? KODevHighlightTone.surface
                  : KODevHighlightTone.night,
            ),
            const SizedBox(height: KODevSpace.space4),
            Text(
              event == null
                  ? 'Entre no amigo secreto com o código ou o link que te mandaram.'
                  : 'Como a galera te chama? É esse nome que quem te tirar vai ver.',
              style: KODevType.body.copyWith(color: colors.inkMuted),
            ),
            const SizedBox(height: KODevSpace.space8),
            if (event == null)
              ..._codeStep(context)
            else
              ..._nameStep(context, event),
          ],
        ),
      ),
    );
  }

  List<Widget> _codeStep(BuildContext context) => [
    TextField(
      key: const Key('join.code'),
      controller: _code,
      enabled: !_busy,
      autocorrect: false,
      textCapitalization: TextCapitalization.characters,
      textInputAction: TextInputAction.go,
      onSubmitted: (_) => _findEvent(),
      decoration: secretoInputDecoration(
        context,
        label: 'Código ou link do convite',
        hint: 'ABC234',
        error: _error,
      ),
    ),
    const SizedBox(height: KODevSpace.space6),
    FilledButton(
      onPressed: _busy ? null : _findEvent,
      child: Text(_busy ? 'Procurando...' : 'Continuar'),
    ),
  ];

  List<Widget> _nameStep(BuildContext context, SecretEvent event) {
    final colors = KODevColors.of(context);
    return [
      KODevCard(
        child: Column(
          key: const Key('join.event'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: KODevSpace.space2,
          children: [
            Align(alignment: Alignment.centerLeft, child: KODevTag(event.code)),
            Text(
              event.name,
              style: KODevType.title.copyWith(color: colors.ink),
            ),
            Text(
              [
                if (event.eventDate case final date?) formatEventDate(date),
                event.participantCount == 1
                    ? '1 pessoa já entrou'
                    : '${event.participantCount} pessoas já entraram',
              ].join('\n'),
              style: KODevType.body.copyWith(color: colors.inkMuted),
            ),
          ],
        ),
      ),
      const SizedBox(height: KODevSpace.space6),
      TextField(
        key: const Key('join.name'),
        controller: _name,
        enabled: !_busy,
        autofocus: true,
        maxLength: 40,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _join(),
        decoration: secretoInputDecoration(
          context,
          label: 'Seu nome',
          error: _error,
        ),
      ),
      const SizedBox(height: KODevSpace.space4),
      FilledButton(
        onPressed: _busy ? null : _join,
        child: Text(_busy ? 'Entrando...' : 'Entrar no amigo secreto'),
      ),
      const SizedBox(height: KODevSpace.space2),
      TextButton(
        onPressed: _busy ? null : _back,
        child: const Text('Usar outro código'),
      ),
    ];
  }
}
