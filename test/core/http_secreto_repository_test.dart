import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puts_secreto/core/api/secreto_api_client.dart';
import 'package:puts_secreto/core/config/api_config.dart';
import 'package:puts_secreto/core/repository/http_secreto_repository.dart';
import 'package:puts_secreto/core/session/secreto_session.dart';
import 'package:puts_secreto/core/storage/token_store.dart';
import 'package:puts_secreto/data/models.dart';
import 'package:puts_secreto/data/secreto_repository.dart';

Map<String, dynamic> event(String id, String code, {String status = 'open'}) =>
    {
      'id': id,
      'name': 'Evento $id',
      'code': code,
      'eventDate': '2026-12-24',
      'suggestedValueCents': 5000,
      'currency': 'BRL',
      'status': status,
      'participantCount': 3,
      'createdAt': '2026-12-01T10:00:00.000Z',
      'drawnAt': null,
      'joinUrl': 'https://secreto.puts.koaladevelopments.com/j/$code',
    };

Map<String, dynamic> person(String id, String name) => {
  'id': id,
  'name': name,
  'joinedAt': '2026-12-02T10:00:00.000Z',
};

Map<String, dynamic> item(String id, String title, [String? url]) => {
  'id': id,
  'title': title,
  'url': url,
  'createdAt': '2026-12-02T10:00:00.000Z',
  'updatedAt': '2026-12-02T10:00:00.000Z',
};

http.Response ok(int status, Object body) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json'},
);

http.Response err(int status, String code) => ok(status, {
  'error': {'code': code, 'message': 'msg $code'},
});

void main() {
  late List<http.Request> requests;
  late http.Response Function(http.Request) handler;
  late InMemoryTokenStore store;
  late HttpSecretoRepository repo;

  setUp(() {
    requests = [];
    store = InMemoryTokenStore();
    handler = (_) => err(500, 'internal_error');
    repo = HttpSecretoRepository(
      SecretoSession(
        api: SecretoApiClient(
          config: ApiConfig(baseUrl: Uri.parse('https://api.test')),
          httpClient: MockClient((r) async {
            requests.add(r);
            return handler(r);
          }),
        ),
        store: store,
      ),
    );
  });

  Future<void> join(String id, String code, String token, DateTime at) =>
      store.write(
        StoredMembership(
          eventId: id,
          eventCode: code,
          eventName: 'Evento $id',
          participantId: 'p-$id',
          participantName: 'Ana',
          token: token,
          joinedAt: at,
        ),
      );

  test('joinEvent maps the event and stores the token', () async {
    handler = (_) => ok(201, {
      'token': 't1',
      'participant': person('p1', 'Ana'),
      'event': event('e1', 'ABC234'),
    });
    final ev = await repo.joinEvent(code: 'abc234', name: 'Ana');
    expect(ev, isA<SecretEvent>());
    expect(ev.id, 'e1');
    expect(ev.status, EventStatus.open);
    expect(ev.eventDate, DateTime(2026, 12, 24));
    expect(ev.suggestedValueCents, 5000);
    expect((await store.read('e1'))!.token, 't1');
  });

  test('joinEvent on an event already joined reuses the token', () async {
    await join('e1', 'ABC234', 't1', DateTime.utc(2026, 12, 2));
    handler = (_) => ok(200, {
      'participant': person('p-e1', 'Ana'),
      'event': event('e1', 'ABC234'),
      'participants': [person('p-e1', 'Ana')],
    });
    final ev = await repo.joinEvent(code: 'ABC234', name: 'Ana');
    expect(ev.id, 'e1');
    expect(requests.single.url.path, '/me');
  });

  test('joinEvent re-joins when the stored token was revoked', () async {
    await join('e1', 'ABC234', 'old', DateTime.utc(2026, 12, 2));
    handler = (r) => r.url.path == '/me'
        ? err(401, 'unauthorized')
        : ok(201, {
            'token': 'new',
            'participant': person('p9', 'Ana'),
            'event': event('e1', 'ABC234'),
          });
    await repo.joinEvent(code: 'ABC234', name: 'Ana');
    expect((await store.read('e1'))!.token, 'new');
  });

  test('recoverAccess stores the token and maps the event', () async {
    handler = (_) => ok(200, {
      'participant': person('p1', 'Ana'),
      'event': event('e1', 'ABC234', status: 'drawn'),
      'participants': [person('p1', 'Ana')],
    });
    final ev = await repo.recoverAccess(token: 'new', code: 'ABC234');
    expect(ev.id, 'e1');
    expect(ev.status, EventStatus.drawn);
    expect((await store.read('e1'))!.token, 'new');
    expect((await repo.joinedEvents()).single.id, 'e1');
  });

  test('recoverAccess with a revoked token is unauthorized', () async {
    handler = (_) => err(401, 'unauthorized');
    await expectLater(
      repo.recoverAccess(token: 'old'),
      throwsA(
        isA<SecretoException>().having(
          (e) => e.code,
          'code',
          SecretoErrorCode.unauthorized,
        ),
      ),
    );
    expect(await store.readAll(), isEmpty);
  });

  test('joinedEvents: oldest first, drops revoked, refreshes data', () async {
    await join('e1', 'AAAAAA', 't1', DateTime.utc(2026, 12, 1));
    await join('e2', 'BBBBBB', 't2', DateTime.utc(2026, 12, 2));
    await join('e3', 'CCCCCC', 't3', DateTime.utc(2026, 12, 3));
    handler = (r) {
      final token = r.headers['Authorization'];
      if (token == 'Bearer t2') return err(401, 'unauthorized');
      final id = token == 'Bearer t1' ? 'e1' : 'e3';
      return ok(200, {
        'participant': person('p', 'Ana'),
        'event': event(id, id == 'e1' ? 'AAAAAA' : 'CCCCCC', status: 'drawn'),
        'participants': [],
      });
    };
    final events = await repo.joinedEvents();
    expect(events.map((e) => e.id), ['e1', 'e3']);
    expect(events.first.isDrawn, isTrue);
    expect(await store.read('e2'), isNull);
  });

  test(
    'joinedEvents fails on network errors instead of hiding events',
    () async {
      await join('e1', 'AAAAAA', 't1', DateTime.utc(2026, 12, 1));
      handler = (_) => throw http.ClientException('offline');
      await expectLater(
        repo.joinedEvents(),
        throwsA(
          isA<SecretoException>().having(
            (e) => e.code,
            'code',
            SecretoErrorCode.network,
          ),
        ),
      );
      expect(await store.read('e1'), isNotNull);
    },
  );

  group('with a membership', () {
    setUp(() => join('e1', 'ABC234', 't1', DateTime.utc(2026, 12, 2)));

    test('updateWishlistItem sends both fields, null url clears', () async {
      handler = (_) => ok(200, {'item': item('i1', 'Livro')});
      await repo.updateWishlistItem('e1', 'i1', title: 'Livro', url: null);
      expect(jsonDecode(requests.last.body), {'title': 'Livro', 'url': null});
      await repo.updateWishlistItem(
        'e1',
        'i1',
        title: 'Livro',
        url: 'https://a.com',
      );
      expect(jsonDecode(requests.last.body), {
        'title': 'Livro',
        'url': 'https://a.com',
      });
    });

    test('match maps receiver and wishlist, null before draw', () async {
      handler = (_) => err(409, 'not_drawn');
      expect(await repo.match('e1'), isNull);
      handler = (_) => ok(200, {
        'receiver': person('p2', 'Beto'),
        'wishlist': [item('i1', 'Caneca', 'https://a.com')],
      });
      final m = await repo.match('e1');
      expect(m!.receiver.name, 'Beto');
      expect(m.wishlist.single.url, 'https://a.com');
    });

    test('errors become data SecretoException with contract codes', () async {
      handler = (_) => err(404, 'not_found');
      await expectLater(
        repo.deleteWishlistItem('e1', 'x'),
        throwsA(
          isA<SecretoException>()
              .having((e) => e.code, 'code', SecretoErrorCode.notFound)
              .having((e) => e.message, 'message', 'msg not_found'),
        ),
      );
    });

    test('leaveEvent only forgets locally', () async {
      await repo.leaveEvent('e1');
      expect(requests, isEmpty);
      await expectLater(
        repo.wishlist('e1'),
        throwsA(
          isA<SecretoException>().having(
            (e) => e.code,
            'code',
            SecretoErrorCode.unauthorized,
          ),
        ),
      );
    });
  });

  test('name_taken passes through', () async {
    handler = (_) => err(409, 'name_taken');
    await expectLater(
      repo.joinEvent(code: 'ABC234', name: 'Ana'),
      throwsA(
        isA<SecretoException>().having(
          (e) => e.code,
          'code',
          SecretoErrorCode.nameTaken,
        ),
      ),
    );
  });
}
