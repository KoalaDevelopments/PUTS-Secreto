import 'models.dart';
import 'secreto_repository.dart';

/// An in-memory [SecretoRepository] with one event, for running the UI before
/// the API is wired in and for widget tests. It follows the contract's rules
/// and messages. Nothing survives a restart.
class MockSecretoRepository implements SecretoRepository {
  /// A repository whose event, with code [code], has or hasn't been [drawn].
  /// [latency] delays every call, to show loading states.
  MockSecretoRepository({
    this.code = 'PUTS26',
    bool drawn = false,
    this.latency = Duration.zero,
  }) {
    _drawn = drawn;
  }

  static const _eventId = 'e-natal';

  final String code;
  final Duration latency;

  late bool _drawn;
  Participant? _me;
  var _nextId = 0;

  final _participants = <Participant>[
    const Participant(id: 'p-ana', name: 'Ana Paula'),
    const Participant(id: 'p-bruno', name: 'Bruno'),
    const Participant(id: 'p-carol', name: 'Carol Souza'),
  ];

  final _wishlists = <String, List<WishlistItem>>{
    'p-ana': [
      const WishlistItem(
        id: 'w-1',
        title: 'Livro "O Hobbit", capa dura',
        url: 'https://example.com/hobbit',
      ),
      const WishlistItem(id: 'w-2', title: 'Caneca térmica preta'),
    ],
    'p-bruno': [const WishlistItem(id: 'w-3', title: 'Meias divertidas')],
    'p-carol': [],
  };

  /// The token [recoverAccess] accepts: it brings back Bruno.
  static const recoveryToken = 'mock-recovery-token-0123456789abcdefghij';

  /// Runs the draw now: this device's participant draws Ana Paula.
  void simulateDraw() => _drawn = true;

  // no timer without latency, so tests can await calls outside of pump
  Future<void> _wait() async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
  }

  SecretEvent _event() => SecretEvent(
    id: _eventId,
    name: 'Natal da Firma',
    code: code,
    eventDate: DateTime(2026, 12, 23),
    suggestedValueCents: 10000,
    status: _drawn ? EventStatus.drawn : EventStatus.open,
    participantCount: _participants.length,
    drawnAt: _drawn ? DateTime.utc(2026, 12, 15, 15) : null,
    joinUrl: 'https://secreto.puts.koaladevelopments.com/j/$code',
  );

  Participant _member(String eventId) {
    final me = _me;
    if (me == null || eventId != _eventId) {
      throw const SecretoException(
        SecretoErrorCode.unauthorized,
        'Este aparelho não está nesse amigo secreto.',
      );
    }
    return me;
  }

  List<WishlistItem> _mine(String eventId) =>
      _wishlists.putIfAbsent(_member(eventId).id, () => []);

  @override
  Future<SecretEvent> previewEvent(String code) async {
    await _wait();
    if (code.toUpperCase() != this.code) {
      throw const SecretoException(
        SecretoErrorCode.notFound,
        'Não achamos nenhum amigo secreto com esse código.',
      );
    }
    return _event();
  }

  @override
  Future<SecretEvent> joinEvent({
    required String code,
    required String name,
  }) async {
    await previewEvent(code);
    final trimmed = name.trim();
    if (_drawn) {
      throw const SecretoException(
        SecretoErrorCode.eventClosed,
        'O sorteio já aconteceu, não dá mais pra entrar.',
      );
    }
    final taken = _participants.any(
      (p) => p.name.toLowerCase() == trimmed.toLowerCase(),
    );
    if (taken) {
      throw const SecretoException(
        SecretoErrorCode.nameTaken,
        'Já tem alguém com esse nome. Use um apelido.',
      );
    }
    final me = Participant(id: 'p-${_nextId++}', name: trimmed);
    _participants.add(me);
    _wishlists[me.id] = [];
    _me = me;
    return _event();
  }

  @override
  Future<SecretEvent> recoverAccess({
    required String token,
    String? code,
  }) async {
    await _wait();
    if (token != recoveryToken) {
      throw const SecretoException(
        SecretoErrorCode.unauthorized,
        'Esse acesso não vale mais. Peça um novo para quem organiza.',
      );
    }
    if (code != null && code.toUpperCase() != this.code) {
      throw const SecretoException(
        SecretoErrorCode.validation,
        'Esse acesso é de outro amigo secreto.',
      );
    }
    _me = _participants.firstWhere((p) => p.id == 'p-bruno');
    return _event();
  }

  @override
  Future<List<SecretEvent>> joinedEvents() async {
    await _wait();
    return [if (_me != null) _event()];
  }

  @override
  Future<Me> me(String eventId) async {
    await _wait();
    return Me(
      participant: _member(eventId),
      event: _event(),
      participants: List.unmodifiable(_participants),
    );
  }

  @override
  Future<List<WishlistItem>> wishlist(String eventId) async {
    await _wait();
    return List.unmodifiable(_mine(eventId));
  }

  @override
  Future<WishlistItem> addWishlistItem(
    String eventId, {
    required String title,
    String? url,
  }) async {
    await _wait();
    final list = _mine(eventId);
    if (list.length >= 30) {
      throw const SecretoException(
        SecretoErrorCode.validation,
        'A wishlist tem no máximo 30 itens.',
      );
    }
    final item = WishlistItem(id: 'w-new-${_nextId++}', title: title, url: url);
    list.add(item);
    return item;
  }

  @override
  Future<WishlistItem> updateWishlistItem(
    String eventId,
    String itemId, {
    required String title,
    String? url,
  }) async {
    await _wait();
    final list = _mine(eventId);
    final index = list.indexWhere((w) => w.id == itemId);
    if (index < 0) {
      throw const SecretoException(
        SecretoErrorCode.notFound,
        'Esse desejo não existe mais.',
      );
    }
    return list[index] = WishlistItem(id: itemId, title: title, url: url);
  }

  @override
  Future<void> deleteWishlistItem(String eventId, String itemId) async {
    await _wait();
    _mine(eventId).removeWhere((w) => w.id == itemId);
  }

  @override
  Future<DrawMatch?> match(String eventId) async {
    await _wait();
    _member(eventId);
    if (!_drawn) return null;
    final receiver = _participants.first;
    return DrawMatch(
      receiver: receiver,
      wishlist: List.unmodifiable(_wishlists[receiver.id] ?? const []),
    );
  }

  @override
  Future<void> leaveEvent(String eventId) async {
    await _wait();
    if (eventId == _eventId) _me = null;
  }
}
