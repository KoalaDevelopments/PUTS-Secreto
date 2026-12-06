import 'app_updater.dart';

/// The web loads the latest version from the server: nothing to update.
AppUpdater createAppUpdater() => NoAppUpdater();
