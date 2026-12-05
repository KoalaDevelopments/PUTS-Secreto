// Runs the core layer against a real API (local `wrangler dev`).
// Skipped unless API_BASE_URL and ADMIN_KEY are set:
//   cd api && npm run dev
//   API_BASE_URL=http://localhost:8787 ADMIN_KEY=dev-admin-key-change-me \
//     flutter test test/integration
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:puts_secreto/core/api/secreto_api_client.dart';
import 'package:puts_secreto/core/api/secreto_exception.dart';
import 'package:puts_secreto/core/config/api_config.dart';
import 'package:puts_secreto/core/links/join_code.dart';
import 'package:puts_secreto/core/session/secreto_session.dart';
import 'package:puts_secreto/core/repository/http_secreto_repository.dart';
import 'package:puts_secreto/core/storage/token_store.dart';

void main() {
  final baseUrl = Platform.environment['API_BASE_URL'];
  final adminKey = Platform.environment['ADMIN_KEY'];
  final skip = baseUrl == null || adminKey == null
      ? 'set API_BASE_URL and ADMIN_KEY to run'
      : null;

  Future<Map<String, dynamic>> admin(
    String method,
    String path, [
    Object? body,
  ]) async {
    final req = http.Request(method, Uri.parse('$baseUrl$path'))
      ..headers['Authorization'] = 'Bearer $adminKey'
      ..headers['Content-Type'] = 'application/json';
    if (body != null) req.body = jsonEncode(body);
    final res = await http.Response.fromStream(await req.send());
    expect(res.statusCode, lessThan(300), reason: res.body);
    return res.body.isEmpty ? {} : jsonDecode(res.body) as Map<String, dynamic>;
  }

  SecretoSession newDevice() => SecretoSession(
    api: SecretoApiClient(config: ApiConfig(baseUrl: Uri.parse(baseUrl!))),
    store: InMemoryTokenStore(),
  );

  test('full participant flow', () async {
    final created = await admin('POST', '/admin/events', {
      'name': 'Teste integração',
      'eventDate': '2026-12-24',
      'suggestedValueCents': 10000,
    });
    final event = created['event'] as Map<String, dynamic>;
    final eventId = event['id'] as String;
    final code = event['code'] as String;
    final joinUrl = event['joinUrl'] as String;
    expect(JoinCode.normalize(code), code);

    try {
      final ana = newDevice();
      final beto = newDevice();
      final caio = newDevice();

      final preview = await ana.previewEvent(code.toLowerCase());
      expect(preview.id, eventId);
      expect(preview.eventDate, DateTime(2026, 12, 24));
      expect(preview.suggestedValueCents, 10000);

      await ana.join(code, name: 'Ana');
      // Join via the link path the deep link would deliver.
      final linkCode = JoinCode.fromUri(
        Uri.parse(joinUrl),
        extraHosts: {Uri.parse(baseUrl!).host},
      );
      await beto.join(linkCode ?? code, name: 'Beto');
      await caio.join(code, name: 'Caio');

      await expectLater(
        newDevice().join(code, name: 'ána'),
        throwsA(
          isA<SecretoException>().having(
            (e) => e.code,
            'code',
            SecretoErrorCode.nameTaken,
          ),
        ),
      );

      final me = await ana.me(eventId);
      expect(
        me.participants.map((p) => p.name),
        containsAll(['Ana', 'Beto', 'Caio']),
      );

      final item = await ana.addWishlistItem(
        eventId,
        title: 'Livro',
        url: 'amazon.com.br/livro',
      );
      expect(item.url, 'https://amazon.com.br/livro');
      final updated = await ana.updateWishlistItem(
        eventId,
        item.id,
        clearUrl: true,
      );
      expect(updated.url, isNull);
      await beto.addWishlistItem(eventId, title: 'Caneca');
      await caio.addWishlistItem(eventId, title: 'Meia');
      final tmp = await ana.addWishlistItem(eventId, title: 'apagar');
      await ana.deleteWishlistItem(eventId, tmp.id);
      expect((await ana.wishlist(eventId)).map((i) => i.title), ['Livro']);

      // Someone else's item is not found.
      await expectLater(
        beto.deleteWishlistItem(eventId, item.id),
        throwsA(
          isA<SecretoException>().having(
            (e) => e.code,
            'code',
            SecretoErrorCode.notFound,
          ),
        ),
      );

      expect(await ana.match(eventId), isNull);

      await admin('POST', '/admin/events/$eventId/draw');

      await expectLater(
        newDevice().join(code, name: 'Davi'),
        throwsA(
          isA<SecretoException>().having(
            (e) => e.code,
            'code',
            SecretoErrorCode.eventClosed,
          ),
        ),
      );

      final receivers = <String>{};
      for (final (device, name) in [
        (ana, 'Ana'),
        (beto, 'Beto'),
        (caio, 'Caio'),
      ]) {
        final m = await device.match(eventId);
        expect(m, isNotNull);
        expect(m!.receiver.name, isNot(name));
        expect(m.wishlist, hasLength(1));
        receivers.add(m.receiver.name);
      }
      expect(receivers, {'Ana', 'Beto', 'Caio'});

      // Admin reissues Ana's token: old one is rejected and dropped locally.
      await admin(
        'POST',
        '/admin/events/$eventId/participants/${me.participant.id}/token',
      );
      await expectLater(
        ana.me(eventId),
        throwsA(
          isA<SecretoException>().having(
            (e) => e.code,
            'code',
            SecretoErrorCode.unauthorized,
          ),
        ),
      );
      expect(await ana.memberships(), isEmpty);
    } finally {
      await admin('DELETE', '/admin/events/$eventId');
    }
  }, skip: skip);

  test('HttpSecretoRepository against the real API', () async {
    final created = await admin('POST', '/admin/events', {'name': 'Repo'});
    final event = created['event'] as Map<String, dynamic>;
    final eventId = event['id'] as String;
    final code = event['code'] as String;
    try {
      HttpSecretoRepository device() => HttpSecretoRepository.create(
        config: ApiConfig(baseUrl: Uri.parse(baseUrl!)),
        store: InMemoryTokenStore(),
      );
      final a = device(), b = device(), c = device();
      await a.joinEvent(code: code, name: 'A');
      // Re-opening the invite on the same device doesn't hit name_taken.
      expect((await a.joinEvent(code: code, name: 'A')).id, eventId);
      await b.joinEvent(code: code, name: 'B');
      await c.joinEvent(code: code, name: 'C');
      final item = await b.addWishlistItem(eventId, title: 'Caneca');
      await b.updateWishlistItem(
        eventId,
        item.id,
        title: 'Caneca azul',
        url: 'https://a.com/c',
      );
      expect(await a.match(eventId), isNull);
      await admin('POST', '/admin/events/$eventId/draw');
      final joined = await a.joinedEvents();
      expect(joined.single.isDrawn, isTrue);
      final m = await a.match(eventId);
      expect(m!.receiver.name, isNot('A'));
      if (m.receiver.name == 'B') {
        expect(m.wishlist.single.title, 'Caneca azul');
      }
    } finally {
      await admin('DELETE', '/admin/events/$eventId');
    }
  }, skip: skip);
}
