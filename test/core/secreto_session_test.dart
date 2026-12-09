import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puts_secreto/core/api/secreto_api_client.dart';
import 'package:puts_secreto/core/api/secreto_exception.dart';
import 'package:puts_secreto/core/config/api_config.dart';
import 'package:puts_secreto/core/session/secreto_session.dart';
import 'package:puts_secreto/core/storage/token_store.dart';

Map<String, dynamic> eventJson({String status = 'open'}) => {
  'id': 'ev1',
  'name': 'Natal PUTS',
  'code': 'ABC234',
  'eventDate': '2026-12-24',
  'suggestedValueCents': 10000,
  'currency': 'BRL',
  'status': status,
  'participantCount': 3,
  'createdAt': '2026-12-01T10:00:00.000Z',
  'drawnAt': status == 'drawn' ? '2026-12-10T10:00:00.000Z' : null,
  'joinUrl': 'https://secreto.puts.koaladevelopments.com/j/ABC234',
};

Map<String, dynamic> participantJson(String id, String name) => {
  'id': id,
  'name': name,
  'joinedAt': '2026-12-02T10:00:00.000Z',
};

Map<String, dynamic> itemJson(String id, String title, [String? url]) => {
  'id': id,
  'title': title,
  'url': url,
  'createdAt': '2026-12-02T10:00:00.000Z',
  'updatedAt': '2026-12-02T10:00:00.000Z',
};

http.Response json(int status, Object? body) => http.Response.bytes(
  body == null ? const [] : utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

http.Response apiError(int status, String code, String message) =>
    json(status, {
      'error': {'code': code, 'message': message},
    });

void main() {
  late List<http.Request> requests;
  late http.Response Function(http.Request) handler;
  late InMemoryTokenStore store;
  late SecretoSession session;

  setUp(() {
    requests = [];
    handler = (_) => json(500, null);
    store = InMemoryTokenStore();
    final client = MockClient((req) async {
      requests.add(req);
      return handler(req);
    });
    session = SecretoSession(
      api: SecretoApiClient(
        config: ApiConfig(baseUrl: Uri.parse('https://api.test/')),
        httpClient: client,
      ),
      store: store,
    );
  });

  Future<void> joinAna() async {
    handler = (_) => json(201, {
      'token': 'tok-ana',
      'participant': participantJson('p1', 'Ana'),
      'event': eventJson(),
    });
    await session.join('abc-234', name: '  Ana ');
  }

  group('join', () {
    test('normalizes code, trims name and stores the token', () async {
      await joinAna();

      final req = requests.single;
      expect(req.method, 'POST');
      expect(req.url.toString(), 'https://api.test/public/events/ABC234/join');
      expect(jsonDecode(req.body), {'name': 'Ana'});
      expect(req.headers['Authorization'], isNull);

      final stored = await store.read('ev1');
      expect(stored!.token, 'tok-ana');
      expect(stored.participantId, 'p1');
      expect(stored.eventCode, 'ABC234');
      expect((await session.membershipForCode('abc234'))?.eventId, 'ev1');
    });

    test('accepts a pasted join link', () async {
      handler = (_) => json(200, {'event': eventJson()});
      final ev = await session.previewEvent(
        'https://secreto.puts.koaladevelopments.com/j/abc234',
      );
      expect(requests.single.url.path, '/public/events/ABC234');
      expect(ev.eventDate, DateTime(2026, 12, 24));
      expect(ev.suggestedValueCents, 10000);
    });

    test(
      'rejects invalid code and empty name without calling the API',
      () async {
        await expectLater(
          session.join('xx', name: 'Ana'),
          throwsA(
            isA<SecretoException>().having(
              (e) => e.code,
              'code',
              SecretoErrorCode.validationError,
            ),
          ),
        );
        await expectLater(
          session.join('ABC234', name: '   '),
          throwsA(
            isA<SecretoException>().having(
              (e) => e.code,
              'code',
              SecretoErrorCode.validationError,
            ),
          ),
        );
        expect(requests, isEmpty);
      },
    );

    test('maps contract errors and keeps the server message', () async {
      handler = (_) => apiError(409, 'name_taken', 'Esse nome já entrou.');
      await expectLater(
        session.join('ABC234', name: 'Ana'),
        throwsA(
          isA<SecretoException>()
              .having((e) => e.code, 'code', SecretoErrorCode.nameTaken)
              .having((e) => e.message, 'message', 'Esse nome já entrou.')
              .having((e) => e.statusCode, 'status', 409),
        ),
      );
      expect(await store.readAll(), isEmpty);
    });
  });

  group('recover', () {
    void meAs(String id, String name, {String code = 'ABC234'}) =>
        handler = (_) => json(200, {
          'participant': participantJson(id, name),
          'event': {...eventJson(), 'code': code},
          'participants': [participantJson(id, name)],
        });

    test('checks the token with GET /me and stores it', () async {
      meAs('p1', 'Ana');
      final res = await session.recover('tok-new', expectedCode: 'abc234');

      final req = requests.single;
      expect(req.method, 'GET');
      expect(req.url.path, '/me');
      expect(req.headers['Authorization'], 'Bearer tok-new');
      expect(res.participant.id, 'p1');

      final stored = await store.read('ev1');
      expect(stored!.token, 'tok-new');
      expect(stored.participantId, 'p1');
      expect(stored.participantName, 'Ana');
      expect(stored.eventCode, 'ABC234');
      expect(stored.joinedAt, DateTime.utc(2026, 12, 2, 10));
    });

    test('replaces a revoked token already on this device', () async {
      await joinAna();
      meAs('p1', 'Ana');
      await session.recover('tok-new');
      expect((await store.readAll()).single.token, 'tok-new');
    });

    test('a revoked token stores nothing and says so', () async {
      handler = (_) => apiError(401, 'unauthorized', 'Token inválido.');
      await expectLater(
        session.recover('tok-old'),
        throwsA(
          isA<SecretoException>()
              .having((e) => e.code, 'code', SecretoErrorCode.unauthorized)
              .having((e) => e.message, 'message', contains('novo')),
        ),
      );
      expect(await store.readAll(), isEmpty);
    });

    test('a token from another event than the link stores nothing', () async {
      meAs('p1', 'Ana', code: 'XYZ789');
      await expectLater(
        session.recover('tok', expectedCode: 'ABC234'),
        throwsA(
          isA<SecretoException>().having(
            (e) => e.code,
            'code',
            SecretoErrorCode.validationError,
          ),
        ),
      );
      expect(await store.readAll(), isEmpty);
    });

    test('network errors pass through and store nothing', () async {
      handler = (_) => throw http.ClientException('offline');
      await expectLater(
        session.recover('tok'),
        throwsA(
          isA<SecretoException>().having(
            (e) => e.code,
            'code',
            SecretoErrorCode.network,
          ),
        ),
      );
      expect(await store.readAll(), isEmpty);
    });
  });

  group('participant routes', () {
    test('send the event token as Bearer', () async {
      await joinAna();
      requests.clear();
      handler = (_) => json(200, {
        'items': [itemJson('i1', 'Livro', 'https://a.com')],
      });

      final items = await session.wishlist('ev1');

      expect(items.single.title, 'Livro');
      expect(requests.single.headers['Authorization'], 'Bearer tok-ana');
      expect(requests.single.url.path, '/me/wishlist');
    });

    test(
      'without membership throws not_joined and never calls the API',
      () async {
        await expectLater(
          session.wishlist('nope'),
          throwsA(
            isA<SecretoException>().having(
              (e) => e.code,
              'code',
              SecretoErrorCode.notJoined,
            ),
          ),
        );
        expect(requests, isEmpty);
      },
    );

    test('401 drops the stored token', () async {
      await joinAna();
      handler = (_) => apiError(401, 'unauthorized', 'Token inválido.');
      await expectLater(
        session.me('ev1'),
        throwsA(
          isA<SecretoException>().having(
            (e) => e.code,
            'code',
            SecretoErrorCode.unauthorized,
          ),
        ),
      );
      expect(await store.read('ev1'), isNull);
    });

    test('other errors keep the token', () async {
      await joinAna();
      handler = (_) => apiError(404, 'not_found', 'Item não existe.');
      await expectLater(
        session.deleteWishlistItem('ev1', 'x'),
        throwsA(isA<SecretoException>()),
      );
      expect(await store.read('ev1'), isNotNull);
    });

    test('me refreshes cached names', () async {
      await joinAna();
      handler = (_) => json(200, {
        'participant': participantJson('p1', 'Ana'),
        'event': {...eventJson(), 'name': 'Natal PUTS 2026'},
        'participants': [
          participantJson('p1', 'Ana'),
          participantJson('p2', 'Beto'),
        ],
      });
      final me = await session.me('ev1');
      expect(me.participants, hasLength(2));
      expect((await store.read('ev1'))!.eventName, 'Natal PUTS 2026');
    });
  });

  group('wishlist', () {
    setUp(joinAna);

    test('add trims title and normalizes url', () async {
      requests.clear();
      handler = (_) => json(201, {'item': itemJson('i1', 'Livro')});
      await session.addWishlistItem(
        'ev1',
        title: ' Livro ',
        url: 'amazon.com.br/x',
      );
      expect(jsonDecode(requests.single.body), {
        'title': 'Livro',
        'url': 'https://amazon.com.br/x',
      });
    });

    test('add with no url sends null', () async {
      requests.clear();
      handler = (_) => json(201, {'item': itemJson('i1', 'Livro')});
      await session.addWishlistItem('ev1', title: 'Livro');
      expect(jsonDecode(requests.single.body), {'title': 'Livro', 'url': null});
    });

    test('add rejects bad url locally', () async {
      requests.clear();
      await expectLater(
        session.addWishlistItem('ev1', title: 'x', url: 'javascript:x'),
        throwsA(isA<SecretoException>()),
      );
      expect(requests, isEmpty);
    });

    test('update sends only changed keys and can clear url', () async {
      requests.clear();
      handler = (_) => json(200, {'item': itemJson('i1', 'Livro')});

      await session.updateWishlistItem('ev1', 'i1', title: 'Livro 2');
      expect(jsonDecode(requests.last.body), {'title': 'Livro 2'});
      expect(requests.last.method, 'PATCH');
      expect(requests.last.url.path, '/me/wishlist/i1');

      await session.updateWishlistItem('ev1', 'i1', clearUrl: true);
      expect(jsonDecode(requests.last.body), {'url': null});

      await session.updateWishlistItem('ev1', 'i1', url: '');
      expect(jsonDecode(requests.last.body), {'url': null});
    });

    test('delete handles 204', () async {
      handler = (_) => http.Response('', 204);
      await session.deleteWishlistItem('ev1', 'i1');
      expect(requests.last.method, 'DELETE');
    });
  });

  group('match', () {
    setUp(joinAna);

    test('returns null before the draw', () async {
      handler = (_) => apiError(409, 'not_drawn', 'Ainda não sorteado.');
      expect(await session.match('ev1'), isNull);
    });

    test('returns receiver and wishlist after the draw', () async {
      handler = (_) => json(200, {
        'receiver': participantJson('p2', 'Beto'),
        'wishlist': [itemJson('i9', 'Caneca')],
      });
      final m = await session.match('ev1');
      expect(m!.receiver.name, 'Beto');
      expect(m.wishlist.single.title, 'Caneca');
    });
  });

  group('transport', () {
    test('network failure becomes SecretoErrorCode.network', () async {
      final s = SecretoSession(
        api: SecretoApiClient(
          config: ApiConfig(baseUrl: Uri.parse('https://api.test')),
          httpClient: MockClient((_) async => throw http.ClientException('x')),
        ),
        store: store,
      );
      await expectLater(
        s.previewEvent('ABC234'),
        throwsA(
          isA<SecretoException>().having(
            (e) => e.code,
            'code',
            SecretoErrorCode.network,
          ),
        ),
      );
    });

    test('non-JSON error body maps by status', () async {
      handler = (_) => http.Response('<html>bad gateway</html>', 502);
      await expectLater(
        session.previewEvent('ABC234'),
        throwsA(
          isA<SecretoException>()
              .having((e) => e.code, 'code', SecretoErrorCode.unknown)
              .having((e) => e.statusCode, 'status', 502),
        ),
      );
    });

    test('unknown error code maps to unknown', () async {
      handler = (_) => apiError(418, 'teapot', 'x');
      await expectLater(
        session.previewEvent('ABC234'),
        throwsA(
          isA<SecretoException>().having(
            (e) => e.code,
            'code',
            SecretoErrorCode.unknown,
          ),
        ),
      );
    });

    test('UTF-8 messages decode correctly', () async {
      handler = (_) => apiError(404, 'not_found', 'Evento não encontrado');
      await expectLater(
        session.previewEvent('ABC234'),
        throwsA(
          isA<SecretoException>().having(
            (e) => e.message,
            'message',
            'Evento não encontrado',
          ),
        ),
      );
    });
  });
}
