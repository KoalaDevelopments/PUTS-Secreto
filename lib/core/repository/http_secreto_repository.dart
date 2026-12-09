import '../../data/models.dart';
import '../../data/secreto_repository.dart' as data;
import '../api/dto.dart';
import '../api/secreto_api_client.dart';
import '../api/secreto_exception.dart' as core;
import '../config/api_config.dart';
import '../session/secreto_session.dart';
import '../storage/token_store.dart';

/// The real [data.SecretoRepository]: [SecretoSession] (HTTP + token storage)
/// with DTOs mapped to the UI models and core errors mapped to
/// [data.SecretoException].
class HttpSecretoRepository implements data.SecretoRepository {
  HttpSecretoRepository(this.session);

  /// Production wiring: `API_BASE_URL` dart-define + secure storage.
  factory HttpSecretoRepository.create({
    ApiConfig? config,
    TokenStore? store,
  }) => HttpSecretoRepository(
    SecretoSession(
      api: SecretoApiClient(config: config ?? ApiConfig.fromEnvironment()),
      store: store ?? SecureTokenStore(),
    ),
  );

  final SecretoSession session;

  @override
  Future<SecretEvent> previewEvent(String code) =>
      _guard(() async => mapEvent(await session.previewEvent(code)));

  @override
  Future<SecretEvent> joinEvent({required String code, required String name}) =>
      _guard(() async {
        // Same device opening the same invite again: reuse the stored token
        // instead of hitting `name_taken`.
        final existing = await session.membershipForCode(code);
        if (existing != null) {
          try {
            return mapEvent((await session.me(existing.eventId)).event);
          } on core.SecretoException catch (e) {
            // Token revoked (session already dropped it): join again below.
            if (e.code != core.SecretoErrorCode.unauthorized) rethrow;
          }
        }
        return mapEvent((await session.join(code, name: name)).event);
      });

  @override
  Future<SecretEvent> recoverAccess({required String token, String? code}) =>
      _guard(
        () async =>
            mapEvent((await session.recover(token, expectedCode: code)).event),
      );

  /// Fresh data from `GET /me` per stored token, oldest join first. Events
  /// whose token was revoked are dropped (the session forgets them); any
  /// other error fails the whole call so the UI can show "sem conexão".
  @override
  Future<List<SecretEvent>> joinedEvents() => _guard(() async {
    final memberships = (await session.memberships()).reversed.toList();
    final results = await Future.wait(
      memberships.map((m) async {
        try {
          return mapEvent((await session.me(m.eventId)).event);
        } on core.SecretoException catch (e) {
          if (e.code == core.SecretoErrorCode.unauthorized ||
              e.code == core.SecretoErrorCode.notFound) {
            await session.forget(m.eventId);
            return null;
          }
          rethrow;
        }
      }),
    );
    return results.whereType<SecretEvent>().toList();
  });

  @override
  Future<Me> me(String eventId) => _guard(() async {
    final res = await session.me(eventId);
    return Me(
      participant: mapParticipant(res.participant),
      event: mapEvent(res.event),
      participants: res.participants.map(mapParticipant).toList(),
    );
  });

  @override
  Future<List<WishlistItem>> wishlist(String eventId) => _guard(
    () async => (await session.wishlist(eventId)).map(mapItem).toList(),
  );

  @override
  Future<WishlistItem> addWishlistItem(
    String eventId, {
    required String title,
    String? url,
  }) => _guard(
    () async =>
        mapItem(await session.addWishlistItem(eventId, title: title, url: url)),
  );

  @override
  Future<WishlistItem> updateWishlistItem(
    String eventId,
    String itemId, {
    required String title,
    String? url,
  }) => _guard(
    () async => mapItem(
      await session.updateWishlistItem(
        eventId,
        itemId,
        title: title,
        url: url,
        clearUrl: url == null,
      ),
    ),
  );

  @override
  Future<void> deleteWishlistItem(String eventId, String itemId) =>
      _guard(() => session.deleteWishlistItem(eventId, itemId));

  @override
  Future<DrawMatch?> match(String eventId) => _guard(() async {
    final res = await session.match(eventId);
    if (res == null) return null;
    return DrawMatch(
      receiver: mapParticipant(res.receiver),
      wishlist: res.wishlist.map(mapItem).toList(),
    );
  });

  @override
  Future<void> leaveEvent(String eventId) => session.forget(eventId);

  Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on core.SecretoException catch (e) {
      throw mapException(e);
    }
  }
}

// Mappers (public for tests).

SecretEvent mapEvent(EventDto e) => SecretEvent(
  id: e.id,
  name: e.name,
  code: e.code,
  eventDate: e.eventDate,
  suggestedValueCents: e.suggestedValueCents,
  currency: e.currency,
  status: e.isDrawn ? EventStatus.drawn : EventStatus.open,
  participantCount: e.participantCount,
  drawnAt: e.drawnAt,
  joinUrl: e.joinUrl,
);

Participant mapParticipant(ParticipantDto p) =>
    Participant(id: p.id, name: p.name, joinedAt: p.joinedAt);

WishlistItem mapItem(WishlistItemDto i) => WishlistItem(
  id: i.id,
  title: i.title,
  url: i.url,
  createdAt: i.createdAt,
  updatedAt: i.updatedAt,
);

/// Core codes keep their wire value. `not_joined` (no local token) becomes
/// `unauthorized`, since for the UI both mean "go back to the join screen".
data.SecretoException mapException(core.SecretoException e) =>
    data.SecretoException(
      e.code == core.SecretoErrorCode.notJoined
          ? data.SecretoErrorCode.unauthorized
          : e.code.wire,
      e.message,
    );
