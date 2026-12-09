import 'models.dart';

/// The contract's error codes, plus [network] for when the server can't be
/// reached.
abstract final class SecretoErrorCode {
  static const validation = 'validation_error';
  static const unauthorized = 'unauthorized';
  static const notFound = 'not_found';
  static const nameTaken = 'name_taken';
  static const eventClosed = 'event_closed';
  static const notDrawn = 'not_drawn';
  static const network = 'network';
}

/// A failed call: the contract's error [code] (see [SecretoErrorCode]) and a
/// PT-BR [message] the screens can show as is.
class SecretoException implements Exception {
  const SecretoException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'SecretoException($code): $message';
}

/// Everything the UI needs from the backend. The screens only talk to this
/// interface: [MockSecretoRepository] runs them until the HTTP one (in
/// `lib/core/`) is wired in.
///
/// A device keeps one participant token per joined event; the methods that take
/// an `eventId` act as this device's participant in that event.
abstract interface class SecretoRepository {
  /// `GET /public/events/:code`: the event, before joining.
  Future<SecretEvent> previewEvent(String code);

  /// `POST /public/events/:code/join`: joins as [name] and keeps the token.
  Future<SecretEvent> joinEvent({required String code, required String name});

  /// Restores this device's place in an event from a [token] the admin panel
  /// reissued ("Gerar novo acesso"): checked with `GET /me`, then kept like a
  /// join. With [code] (from the recovery link), the token must be for that
  /// event.
  Future<SecretEvent> recoverAccess({required String token, String? code});

  /// The events this device holds a token for, most recently joined last.
  Future<List<SecretEvent>> joinedEvents();

  /// `GET /me`.
  Future<Me> me(String eventId);

  /// `GET /me/wishlist`, oldest first.
  Future<List<WishlistItem>> wishlist(String eventId);

  /// `POST /me/wishlist`.
  Future<WishlistItem> addWishlistItem(
    String eventId, {
    required String title,
    String? url,
  });

  /// `PATCH /me/wishlist/:itemId`, with both fields: a null [url] clears it.
  Future<WishlistItem> updateWishlistItem(
    String eventId,
    String itemId, {
    required String title,
    String? url,
  });

  /// `DELETE /me/wishlist/:itemId`.
  Future<void> deleteWishlistItem(String eventId, String itemId);

  /// `GET /me/match`. Null before the draw (`409 not_drawn`).
  Future<DrawMatch?> match(String eventId);

  /// Forgets this device's token for the event. Nothing changes on the server.
  Future<void> leaveEvent(String eventId);
}
