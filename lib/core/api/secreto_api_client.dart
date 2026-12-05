import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'dto.dart';
import 'secreto_exception.dart';

/// Low-level HTTP client for the public and participant routes of API v1.
///
/// Stateless: the participant token is passed per call. Token persistence and
/// multi-event handling live in [SecretoSession].
class SecretoApiClient {
  SecretoApiClient({required this.config, http.Client? httpClient})
    : _http = httpClient ?? http.Client();

  final ApiConfig config;
  final http.Client _http;

  void close() => _http.close();

  // Public

  Future<EventDto> getPublicEvent(String code) async {
    final json = await _send('GET', '/public/events/${_seg(code)}');
    return EventDto.fromJson(json!['event'] as Json);
  }

  Future<JoinResponseDto> join(String code, {required String name}) async {
    final json = await _send(
      'POST',
      '/public/events/${_seg(code)}/join',
      body: {'name': name},
    );
    return JoinResponseDto.fromJson(json!);
  }

  // Participant

  Future<MeResponseDto> getMe(String token) async {
    final json = await _send('GET', '/me', token: token);
    return MeResponseDto.fromJson(json!);
  }

  Future<List<WishlistItemDto>> getWishlist(String token) async {
    final json = await _send('GET', '/me/wishlist', token: token);
    return wishlistItemsFromJson(json!['items'], WishlistItemDto.fromJson);
  }

  Future<WishlistItemDto> createWishlistItem(
    String token, {
    required String title,
    String? url,
  }) async {
    final json = await _send(
      'POST',
      '/me/wishlist',
      token: token,
      body: {'title': title, 'url': url},
    );
    return WishlistItemDto.fromJson(json!['item'] as Json);
  }

  /// Only the keys present in [changes] are sent. Use `{'url': null}` to clear
  /// the link.
  Future<WishlistItemDto> updateWishlistItem(
    String token,
    String itemId,
    Map<String, Object?> changes,
  ) async {
    final json = await _send(
      'PATCH',
      '/me/wishlist/${_seg(itemId)}',
      token: token,
      body: changes,
    );
    return WishlistItemDto.fromJson(json!['item'] as Json);
  }

  Future<void> deleteWishlistItem(String token, String itemId) =>
      _send('DELETE', '/me/wishlist/${_seg(itemId)}', token: token);

  /// Throws [SecretoException] with [SecretoErrorCode.notDrawn] before the
  /// draw.
  Future<MatchResponseDto> getMatch(String token) async {
    final json = await _send('GET', '/me/match', token: token);
    return MatchResponseDto.fromJson(json!);
  }

  // Plumbing

  String _seg(String value) => Uri.encodeComponent(value);

  Future<Json?> _send(
    String method,
    String path, {
    String? token,
    Object? body,
  }) async {
    final request = http.Request(method, config.resolve(path))
      ..headers['Accept'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final http.Response response;
    try {
      final streamed = await _http.send(request).timeout(config.timeout);
      response = await http.Response.fromStream(streamed)
          .timeout(config.timeout);
    } on TimeoutException catch (e) {
      throw SecretoException(
        SecretoErrorCode.network,
        'O servidor demorou para responder. Tente de novo.',
        cause: e,
      );
    } on Exception catch (e) {
      // ClientException (SocketException/TLS wrapped by IOClient/BrowserClient).
      // dart:io is not imported so this stays web-compatible.
      throw _offline(e);
    }

    final status = response.statusCode;
    if (status == 204) return null;

    Object? decoded;
    if (response.bodyBytes.isNotEmpty) {
      try {
        decoded = jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException catch (e) {
        throw SecretoException(
          SecretoErrorCode.unknown,
          'Resposta inválida do servidor.',
          statusCode: status,
          cause: e,
        );
      }
    }

    if (status >= 200 && status < 300) {
      if (decoded is Json) return decoded;
      if (decoded == null) return null;
      throw SecretoException(
        SecretoErrorCode.unknown,
        'Resposta inválida do servidor.',
        statusCode: status,
      );
    }

    final error = decoded is Json ? decoded['error'] : null;
    if (error is Json) {
      throw SecretoException(
        SecretoErrorCode.fromWire(error['code'] as String?),
        error['message'] as String? ?? 'Erro inesperado.',
        statusCode: status,
        details: error['details'],
      );
    }
    throw SecretoException(
      status == 401
          ? SecretoErrorCode.unauthorized
          : status == 404
          ? SecretoErrorCode.notFound
          : SecretoErrorCode.unknown,
      'Erro inesperado ($status).',
      statusCode: status,
    );
  }

  SecretoException _offline(Object cause) => SecretoException(
    SecretoErrorCode.network,
    'Sem conexão com o servidor. Verifique sua internet.',
    cause: cause,
  );
}
