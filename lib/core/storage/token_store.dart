import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// What the app keeps per joined event. The token is the only credential;
/// the rest is cache so the home screen can list events offline.
class StoredMembership {
  const StoredMembership({
    required this.eventId,
    required this.eventCode,
    required this.eventName,
    required this.participantId,
    required this.participantName,
    required this.token,
    required this.joinedAt,
  });

  factory StoredMembership.fromJson(Map<String, dynamic> json) =>
      StoredMembership(
        eventId: json['eventId'] as String,
        eventCode: json['eventCode'] as String,
        eventName: json['eventName'] as String,
        participantId: json['participantId'] as String,
        participantName: json['participantName'] as String,
        token: json['token'] as String,
        joinedAt: DateTime.parse(json['joinedAt'] as String),
      );

  final String eventId;
  final String eventCode;
  final String eventName;
  final String participantId;
  final String participantName;
  final String token;
  final DateTime joinedAt;

  Map<String, dynamic> toJson() => {
    'eventId': eventId,
    'eventCode': eventCode,
    'eventName': eventName,
    'participantId': participantId,
    'participantName': participantName,
    'token': token,
    'joinedAt': joinedAt.toUtc().toIso8601String(),
  };

  StoredMembership copyWith({String? eventName, String? participantName}) =>
      StoredMembership(
        eventId: eventId,
        eventCode: eventCode,
        eventName: eventName ?? this.eventName,
        participantId: participantId,
        participantName: participantName ?? this.participantName,
        token: token,
        joinedAt: joinedAt,
      );
}

/// Persists one [StoredMembership] per event (API tokens are per event).
abstract interface class TokenStore {
  Future<List<StoredMembership>> readAll();
  Future<StoredMembership?> read(String eventId);
  Future<void> write(StoredMembership membership);
  Future<void> delete(String eventId);
}

/// Keychain (iOS/macOS) / EncryptedSharedPreferences-backed (Android) store.
/// Everything is kept under a single key as a JSON map keyed by event id.
class SecureTokenStore implements TokenStore {
  SecureTokenStore([FlutterSecureStorage? storage])
    : _storage =
          storage ??
          // The data protection keychain needs a signing team and a
          // keychain-access-groups entitlement; ad-hoc signed macOS builds
          // fail with errSecMissingEntitlement (-34018). The legacy keychain
          // works without either.
          const FlutterSecureStorage(
            mOptions: MacOsOptions(usesDataProtectionKeychain: false),
          );

  static const _key = 'puts_secreto.memberships.v1';

  final FlutterSecureStorage _storage;

  Future<Map<String, StoredMembership>> _load() async {
    final raw = await _storage.read(key: _key);
    if (raw == null || raw.isEmpty) return {};
    try {
      final map = (jsonDecode(raw) as Map<String, dynamic>);
      return map.map(
        (k, v) =>
            MapEntry(k, StoredMembership.fromJson(v as Map<String, dynamic>)),
      );
    } on Object {
      // Corrupt entry: start clean instead of crashing on launch.
      await _storage.delete(key: _key);
      return {};
    }
  }

  Future<void> _save(Map<String, StoredMembership> map) => _storage.write(
    key: _key,
    value: jsonEncode(map.map((k, v) => MapEntry(k, v.toJson()))),
  );

  @override
  Future<List<StoredMembership>> readAll() async {
    final list = (await _load()).values.toList()
      ..sort((a, b) => b.joinedAt.compareTo(a.joinedAt));
    return list;
  }

  @override
  Future<StoredMembership?> read(String eventId) async =>
      (await _load())[eventId];

  @override
  Future<void> write(StoredMembership membership) async {
    final map = await _load();
    map[membership.eventId] = membership;
    await _save(map);
  }

  @override
  Future<void> delete(String eventId) async {
    final map = await _load();
    if (map.remove(eventId) != null) await _save(map);
  }
}

/// For tests and the mock flavour.
class InMemoryTokenStore implements TokenStore {
  final Map<String, StoredMembership> _map = {};

  @override
  Future<List<StoredMembership>> readAll() async =>
      _map.values.toList()..sort((a, b) => b.joinedAt.compareTo(a.joinedAt));

  @override
  Future<StoredMembership?> read(String eventId) async => _map[eventId];

  @override
  Future<void> write(StoredMembership membership) async =>
      _map[membership.eventId] = membership;

  @override
  Future<void> delete(String eventId) async => _map.remove(eventId);
}
