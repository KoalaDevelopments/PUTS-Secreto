/// Domain models, with the field names of the API contract v1
/// (`api/CONTRACT.md`). JSON mapping lives with the HTTP repository.
library;

/// Whether the draw has run.
enum EventStatus { open, drawn }

/// An "amigo secreto" (the contract's `Event`): created by the admin, joined by
/// code or link.
class SecretEvent {
  const SecretEvent({
    required this.id,
    required this.name,
    required this.code,
    required this.eventDate,
    required this.suggestedValueCents,
    required this.status,
    required this.participantCount,
    required this.joinUrl,
    this.currency = 'BRL',
    this.drawnAt,
  });

  final String id;
  final String name;

  /// 6 characters, A-Z and 2-9.
  final String code;

  /// The day of the exchange, without time. Null when not set.
  final DateTime? eventDate;

  /// In cents of [currency]. Null when the admin set none.
  final int? suggestedValueCents;

  final String currency;
  final EventStatus status;
  final int participantCount;
  final DateTime? drawnAt;

  /// The invite deep link, `https://<host>/j/<code>`.
  final String joinUrl;

  bool get isDrawn => status == EventStatus.drawn;
}

/// Someone in an event. Name only: there are no accounts.
class Participant {
  const Participant({required this.id, required this.name, this.joinedAt});

  final String id;
  final String name;
  final DateTime? joinedAt;

  @override
  bool operator ==(Object other) => other is Participant && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// One wish: a title and, optionally, where to buy it.
class WishlistItem {
  const WishlistItem({
    required this.id,
    required this.title,
    this.url,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String title;

  /// The purchase link, http(s). Null when the person gave none.
  final String? url;

  final DateTime? createdAt;
  final DateTime? updatedAt;
}

/// `GET /me`: who this device is in an event, and who else is in it.
class Me {
  const Me({
    required this.participant,
    required this.event,
    required this.participants,
  });

  final Participant participant;
  final SecretEvent event;
  final List<Participant> participants;
}

/// `GET /me/match`: who the participant drew and that person's wishlist.
/// (Not `Match`, which `dart:core` already has.)
class DrawMatch {
  const DrawMatch({required this.receiver, required this.wishlist});

  final Participant receiver;
  final List<WishlistItem> wishlist;
}
