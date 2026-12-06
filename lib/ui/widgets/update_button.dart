import 'package:kodev_ui/kodev_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/updates/app_updater.dart';
import 'secreto_icons.dart';

/// Gives the screens the app's [AppUpdater].
class AppUpdateScope extends InheritedWidget {
  const AppUpdateScope({
    super.key,
    required this.updater,
    required super.child,
  });

  final AppUpdater updater;

  static AppUpdater? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppUpdateScope>()?.updater;

  @override
  bool updateShouldNotify(AppUpdateScope oldWidget) =>
      updater != oldWidget.updater;
}

/// The "update" button for the top right of the screen, shown only while an
/// update waits for a restart.
///
/// On Windows a click installs it and restarts the app. With code push
/// (Android, iOS, macOS) the app can't restart itself, so a click explains
/// that the update runs from the next time the app opens.
class UpdateButton extends StatelessWidget {
  const UpdateButton({super.key});

  @override
  Widget build(BuildContext context) {
    final updater = AppUpdateScope.maybeOf(context);
    if (updater == null) return const SizedBox.shrink();
    return ValueListenableBuilder(
      valueListenable: updater.state,
      builder: (context, state, _) {
        final applying = state.status == AppUpdateStatus.applying;
        if (state.status != AppUpdateStatus.ready && !applying) {
          return const SizedBox.shrink();
        }
        final colors = KODevColors.of(context);
        final version = state.version;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: KODevSpace.space1),
          child: Tooltip(
            message: state.canRestart
                ? 'Instalar${version == null ? '' : ' a versão $version'} e reiniciar'
                : 'Atualização baixada',
            child: FilledButton.icon(
              key: const Key('update.button'),
              style: FilledButton.styleFrom(
                backgroundColor: colors.success,
                foregroundColor: colors.bg,
                visualDensity: VisualDensity.compact,
              ),
              onPressed: applying
                  ? null
                  : () => state.canRestart
                        ? updater.restartToUpdate()
                        : _explain(context),
              icon: const KODevIcon(SecretoIcons.update),
              label: Text(applying ? 'Reiniciando...' : 'Atualizar'),
            ),
          ),
        );
      },
    );
  }

  static Future<void> _explain(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Atualização pronta'),
      content: const Text(
        'A versão nova já foi baixada. Feche o app e abra de novo para usar.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Entendi'),
        ),
      ],
    ),
  );
}
