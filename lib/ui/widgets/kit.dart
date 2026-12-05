import 'package:kodev_ui/kodev_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A short section header in the signature style, as in the KODevUI example.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.text, {super.key, this.first = false});

  final String text;

  /// The first header of a page: no gap above it.
  final bool first;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(
      top: first ? 0 : KODevSpace.space12,
      bottom: KODevSpace.space4,
    ),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: KODevType.signature.copyWith(
          color: KODevColors.of(context).inkAccent,
        ),
      ),
    ),
  );
}

/// The text field decoration, from the Design System tokens.
///
/// KODevUI doesn't specify a TextField yet (KODevUI issue #32), so this keeps
/// to its rules: square corners, `border`/`borderStrong` lines, the focus ring
/// and `danger` for errors. Move it to KODevUI once the component exists.
InputDecoration secretoInputDecoration(
  BuildContext context, {
  required String label,
  String? hint,
  String? error,
}) {
  final colors = KODevColors.of(context);
  OutlineInputBorder line(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    errorText: error,
    filled: true,
    fillColor: colors.bgRaised,
    labelStyle: KODevType.body.copyWith(color: colors.inkMuted),
    floatingLabelStyle: KODevType.caption.copyWith(color: colors.inkAccent),
    hintStyle: KODevType.body.copyWith(color: colors.inkMuted),
    errorStyle: KODevType.caption.copyWith(
      color: colors.danger,
      letterSpacing: 0,
    ),
    errorMaxLines: 3,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: KODevSpace.space4,
      vertical: KODevSpace.space3,
    ),
    border: line(colors.borderStrong),
    enabledBorder: line(colors.borderStrong),
    focusedBorder: line(colors.focusRing, 2),
    errorBorder: line(colors.danger),
    focusedErrorBorder: line(colors.danger, 2),
  );
}

/// A label over a value, for event details.
class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  final List<String> icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = KODevColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: KODevSpace.space4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: KODevSpace.space3,
        children: [
          KODevIcon(icon, color: colors.inkAccent),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: KODevType.caption.copyWith(color: colors.inkMuted),
                ),
                Text(value, style: KODevType.bold.copyWith(color: colors.ink)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A centred message with an optional action: empty states and errors.
class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.title,
    this.body,
    this.action,
    this.onAction,
    this.danger = false,
  });

  final String title;
  final String? body;
  final String? action;
  final VoidCallback? onAction;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final colors = KODevColors.of(context);
    return Padding(
      padding: const EdgeInsets.all(KODevSpace.space6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: KODevSpace.space3,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: KODevType.title.copyWith(
              color: danger ? colors.danger : colors.ink,
            ),
          ),
          if (body case final body?)
            Text(
              body,
              textAlign: TextAlign.center,
              style: KODevType.body.copyWith(color: colors.inkMuted),
            ),
          if (action case final action?)
            Padding(
              padding: const EdgeInsets.only(top: KODevSpace.space3),
              child: OutlinedButton(onPressed: onAction, child: Text(action)),
            ),
        ],
      ),
    );
  }
}

/// The loading state: the Koalita, then a line saying what is loading.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.label = 'Carregando'});

  final String label;

  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(
      liveRegion: true,
      label: label,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: KODevSpace.space4,
        children: [
          const KODevKoalita(size: 48, decorative: true),
          ExcludeSemantics(
            child: Text(
              '$label...',
              style: KODevType.caption.copyWith(
                color: KODevColors.of(context).inkMuted,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// The Design System's Toast.
void showToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Asks a yes or no question. KODevUI has no dialog yet, so this one follows
/// the Card's surface: `bgRaised`, a `border` line, square corners.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
}) async {
  final colors = KODevColors.of(context);
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: colors.bgRaised,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(side: BorderSide(color: colors.border)),
      title: Text(title, style: KODevType.title.copyWith(color: colors.ink)),
      content: Text(body, style: KODevType.body.copyWith(color: colors.ink)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return result ?? false;
}
