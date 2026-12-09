import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/secreto_repository.dart';

/// The event this device is in, shared by the screens. Null before joining and
/// after leaving. With several joined events it opens the last one; a picker
/// can come later.
class SessionController extends ChangeNotifier {
  SessionController(this.repository);

  final SecretoRepository repository;

  SecretEvent? _event;
  SecretEvent? get event => _event;

  var _restored = false;

  /// Whether [restore] has finished, so the app knows which screen to open.
  bool get restored => _restored;

  Future<void> restore() async {
    try {
      final events = await repository.joinedEvents();
      _event = events.isEmpty ? null : events.last;
    } finally {
      _restored = true;
      notifyListeners();
    }
  }

  Future<void> join({required String code, required String name}) async {
    _event = await repository.joinEvent(code: code, name: name);
    notifyListeners();
  }

  Future<void> recover({required String token, String? code}) async {
    _event = await repository.recoverAccess(token: token, code: code);
    notifyListeners();
  }

  Future<void> leave() async {
    final event = _event;
    if (event != null) await repository.leaveEvent(event.id);
    _event = null;
    notifyListeners();
  }
}

/// Hands the repository and the session to the screens below it.
class SecretoScope extends InheritedNotifier<SessionController> {
  const SecretoScope({
    super.key,
    required SessionController session,
    required super.child,
  }) : super(notifier: session);

  static SessionController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SecretoScope>();
    assert(scope != null, 'No SecretoScope above this widget.');
    return scope!.notifier!;
  }

  /// The repository, without rebuilding when the session changes.
  static SecretoRepository repositoryOf(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<SecretoScope>();
    assert(scope != null, 'No SecretoScope above this widget.');
    return scope!.notifier!.repository;
  }
}
