import '../api/dto.dart';
import '../api/secreto_api_client.dart';
import '../api/secreto_exception.dart';
import '../links/join_code.dart';
import '../rules/validators.dart';
import '../storage/token_store.dart';

/// App-level rules on top of [SecretoApiClient]:
/// - one token per joined event, persisted in [TokenStore];
/// - input normalization/validation before hitting the network;
/// - `not_drawn` becomes `null` from [match];
/// - a `401` on a participant route means the admin reissued the token (or the
///   event is gone): the local membership is dropped and the error rethrown,
///   so the UI can send the user back to the join screen.
///
/// The UI talks to this through the `SecretoRepository` adapter in lib/data/.
class SecretoSession {
  SecretoSession({required this.api, required this.store});

  final SecretoApiClient api;
  final TokenStore store;

  // Joining

  Future<EventDto> previewEvent(String codeOrLink) async =>
      api.getPublicEvent(_requireCode(codeOrLink));

  /// Joins and stores the token. If this device already joined the event,
  /// the server will answer `name_taken` for the same name; callers should
  /// check [membershipForCode] first and skip the join.
  Future<JoinResponseDto> join(
    String codeOrLink, {
    required String name,
  }) async {
    final code = _requireCode(codeOrLink);
    final nameError = SecretoRules.validateName(name);
    if (nameError != null) {
      throw SecretoException(SecretoErrorCode.validationError, nameError);
    }
    final res = await api.join(code, name: name.trim());
    await store.write(
      StoredMembership(
        eventId: res.event.id,
        eventCode: res.event.code,
        eventName: res.event.name,
        participantId: res.participant.id,
        participantName: res.participant.name,
        token: res.token,
        joinedAt: res.participant.joinedAt,
      ),
    );
    return res;
  }

  /// Restores this device's membership from a token the admin reissued
  /// (recovery link or pasted token). The token is checked with `GET /me`
  /// before anything is stored; a membership already on this device for the
  /// same event is replaced. When the link carried an [expectedCode], the
  /// token must belong to that event.
  Future<MeResponseDto> recover(String token, {String? expectedCode}) async {
    final MeResponseDto res;
    try {
      res = await api.getMe(token);
    } on SecretoException catch (e) {
      if (e.code == SecretoErrorCode.unauthorized) {
        throw SecretoException(
          SecretoErrorCode.unauthorized,
          'Esse acesso não vale mais. Peça um novo para quem organiza.',
          statusCode: e.statusCode,
        );
      }
      rethrow;
    }
    if (expectedCode != null &&
        res.event.code.toUpperCase() != expectedCode.toUpperCase()) {
      throw _invalid('Esse acesso é de outro amigo secreto.');
    }
    await store.write(
      StoredMembership(
        eventId: res.event.id,
        eventCode: res.event.code,
        eventName: res.event.name,
        participantId: res.participant.id,
        participantName: res.participant.name,
        token: token,
        joinedAt: res.participant.joinedAt,
      ),
    );
    return res;
  }

  Future<List<StoredMembership>> memberships() => store.readAll();

  Future<StoredMembership?> membershipForCode(String codeOrLink) async {
    final code = JoinCode.fromUserInput(codeOrLink);
    if (code == null) return null;
    final all = await store.readAll();
    for (final m in all) {
      if (m.eventCode.toUpperCase() == code) return m;
    }
    return null;
  }

  /// Forgets the event on this device only. There is no "leave" route in v1.
  Future<void> forget(String eventId) => store.delete(eventId);

  // Participant

  Future<MeResponseDto> me(String eventId) => _authed(eventId, (t) async {
    final res = await api.getMe(t.token);
    // Keep the cached name fresh for offline listing.
    if (res.event.name != t.eventName ||
        res.participant.name != t.participantName) {
      await store.write(
        t.copyWith(
          eventName: res.event.name,
          participantName: res.participant.name,
        ),
      );
    }
    return res;
  });

  Future<List<WishlistItemDto>> wishlist(String eventId) =>
      _authed(eventId, (t) => api.getWishlist(t.token));

  Future<WishlistItemDto> addWishlistItem(
    String eventId, {
    required String title,
    String? url,
  }) async {
    _validateItem(title: title, url: url);
    return _authed(
      eventId,
      (t) => api.createWishlistItem(
        t.token,
        title: title.trim(),
        url: SecretoRules.normalizeUrl(url),
      ),
    );
  }

  /// Pass [title] and/or [url] to change them. [clearUrl] removes the link.
  Future<WishlistItemDto> updateWishlistItem(
    String eventId,
    String itemId, {
    String? title,
    String? url,
    bool clearUrl = false,
  }) async {
    final changes = <String, Object?>{};
    if (title != null) {
      final err = SecretoRules.validateWishlistTitle(title);
      if (err != null) throw _invalid(err);
      changes['title'] = title.trim();
    }
    if (clearUrl || (url != null && url.trim().isEmpty)) {
      changes['url'] = null;
    } else if (url != null) {
      final err = SecretoRules.validateWishlistUrl(url);
      if (err != null) throw _invalid(err);
      changes['url'] = SecretoRules.normalizeUrl(url);
    }
    if (changes.isEmpty) {
      throw _invalid('Nada para atualizar.');
    }
    return _authed(
      eventId,
      (t) => api.updateWishlistItem(t.token, itemId, changes),
    );
  }

  Future<void> deleteWishlistItem(String eventId, String itemId) =>
      _authed(eventId, (t) => api.deleteWishlistItem(t.token, itemId));

  /// Who I drew and their wishlist, or `null` while the event isn't drawn.
  Future<MatchResponseDto?> match(String eventId) =>
      _authed(eventId, (t) async {
        try {
          return await api.getMatch(t.token);
        } on SecretoException catch (e) {
          if (e.code == SecretoErrorCode.notDrawn) return null;
          rethrow;
        }
      });

  // Helpers

  Future<T> _authed<T>(
    String eventId,
    Future<T> Function(StoredMembership m) call,
  ) async {
    final membership = await store.read(eventId);
    if (membership == null) {
      throw const SecretoException(
        SecretoErrorCode.notJoined,
        'Você não participa deste amigo secreto neste aparelho.',
      );
    }
    try {
      return await call(membership);
    } on SecretoException catch (e) {
      if (e.code == SecretoErrorCode.unauthorized) {
        await store.delete(eventId);
      }
      rethrow;
    }
  }

  String _requireCode(String codeOrLink) {
    final code = JoinCode.fromUserInput(codeOrLink);
    if (code == null) throw _invalid('Código inválido.');
    return code;
  }

  void _validateItem({required String title, String? url}) {
    final err =
        SecretoRules.validateWishlistTitle(title) ??
        SecretoRules.validateWishlistUrl(url);
    if (err != null) throw _invalid(err);
  }

  SecretoException _invalid(String message) =>
      SecretoException(SecretoErrorCode.validationError, message);
}
