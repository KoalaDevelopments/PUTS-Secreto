// Wire models for API contract v1 (api/CONTRACT.md, api/src/contract.ts).
// These mirror the JSON exactly. UI-facing models live in lib/data/ and are
// mapped from these.

typedef Json = Map<String, dynamic>;

enum EventStatusDto { open, drawn }

class EventDto {
  const EventDto({
    required this.id,
    required this.name,
    required this.code,
    required this.eventDate,
    required this.suggestedValueCents,
    required this.currency,
    required this.status,
    required this.participantCount,
    required this.createdAt,
    required this.drawnAt,
    required this.joinUrl,
  });

  factory EventDto.fromJson(Json json) => EventDto(
    id: json['id'] as String,
    name: json['name'] as String,
    code: json['code'] as String,
    eventDate: _date(json['eventDate'] as String?),
    suggestedValueCents: (json['suggestedValueCents'] as num?)?.toInt(),
    currency: json['currency'] as String? ?? 'BRL',
    status: json['status'] == 'drawn'
        ? EventStatusDto.drawn
        : EventStatusDto.open,
    participantCount: (json['participantCount'] as num?)?.toInt() ?? 0,
    createdAt: DateTime.parse(json['createdAt'] as String),
    drawnAt: _dateTime(json['drawnAt'] as String?),
    joinUrl: json['joinUrl'] as String,
  );

  final String id;
  final String name;
  final String code;

  /// Calendar date (no time). Built as a local `DateTime` at midnight so it
  /// doesn't shift a day when displayed.
  final DateTime? eventDate;
  final int? suggestedValueCents;
  final String currency;
  final EventStatusDto status;
  final int participantCount;
  final DateTime createdAt;
  final DateTime? drawnAt;
  final String joinUrl;

  bool get isDrawn => status == EventStatusDto.drawn;
}

class ParticipantDto {
  const ParticipantDto({
    required this.id,
    required this.name,
    required this.joinedAt,
  });

  factory ParticipantDto.fromJson(Json json) => ParticipantDto(
    id: json['id'] as String,
    name: json['name'] as String,
    joinedAt: DateTime.parse(json['joinedAt'] as String),
  );

  final String id;
  final String name;
  final DateTime joinedAt;
}

class WishlistItemDto {
  const WishlistItemDto({
    required this.id,
    required this.title,
    required this.url,
    required this.createdAt,
    required this.updatedAt,
  });

  factory WishlistItemDto.fromJson(Json json) => WishlistItemDto(
    id: json['id'] as String,
    title: json['title'] as String,
    url: json['url'] as String?,
    createdAt: DateTime.parse(json['createdAt'] as String),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
  );

  final String id;
  final String title;
  final String? url;
  final DateTime createdAt;
  final DateTime updatedAt;
}

class JoinResponseDto {
  const JoinResponseDto({
    required this.token,
    required this.participant,
    required this.event,
  });

  factory JoinResponseDto.fromJson(Json json) => JoinResponseDto(
    token: json['token'] as String,
    participant: ParticipantDto.fromJson(json['participant'] as Json),
    event: EventDto.fromJson(json['event'] as Json),
  );

  final String token;
  final ParticipantDto participant;
  final EventDto event;
}

class MeResponseDto {
  const MeResponseDto({
    required this.participant,
    required this.event,
    required this.participants,
  });

  factory MeResponseDto.fromJson(Json json) => MeResponseDto(
    participant: ParticipantDto.fromJson(json['participant'] as Json),
    event: EventDto.fromJson(json['event'] as Json),
    participants: _list(json['participants'], ParticipantDto.fromJson),
  );

  final ParticipantDto participant;
  final EventDto event;
  final List<ParticipantDto> participants;
}

class MatchResponseDto {
  const MatchResponseDto({required this.receiver, required this.wishlist});

  factory MatchResponseDto.fromJson(Json json) => MatchResponseDto(
    receiver: ParticipantDto.fromJson(json['receiver'] as Json),
    wishlist: _list(json['wishlist'], WishlistItemDto.fromJson),
  );

  final ParticipantDto receiver;
  final List<WishlistItemDto> wishlist;
}

List<T> wishlistItemsFromJson<T>(Object? raw, T Function(Json) map) =>
    _list(raw, map);

List<T> _list<T>(Object? raw, T Function(Json) map) =>
    (raw as List<dynamic>? ?? const []).cast<Json>().map(map).toList();

DateTime? _dateTime(String? value) =>
    value == null ? null : DateTime.parse(value);

DateTime? _date(String? value) {
  if (value == null) return null;
  final parts = value.split('-');
  if (parts.length != 3) throw FormatException('Invalid date: $value');
  return DateTime(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
}
