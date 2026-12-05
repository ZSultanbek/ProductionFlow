import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:productionflow/core/api/api_client.dart';
import 'package:productionflow/core/api/api_exception.dart';

import '../../fakes/memory_secure_store.dart';

ApiClient _answering(int status, [String body = '{}']) => ApiClient(
  MockClient((_) async => http.Response(body, status)),
  host: 'example.com',
);

void main() {
  group('ApiClient request', () {
    test('adds the Bearer token from the store (R9)', () async {
      http.BaseRequest? sent;
      final api = ApiClient(
        MockClient((request) async {
          sent = request;
          return http.Response('{}', 200);
        }),
        host: 'example.com',
        store: MemorySecureStore('t0ken'),
      );

      await api.get('/x');

      expect(sent?.headers['Authorization'], 'Bearer t0ken');
      expect(sent?.url.scheme, 'https');
    });

    test('names the app: Photon refuses the default Dart agent', () async {
      http.BaseRequest? sent;
      final api = ApiClient(
        MockClient((request) async {
          sent = request;
          return http.Response('{}', 200);
        }),
        host: 'example.com',
      );

      await api.get('/x');

      expect(sent?.headers['User-Agent'], 'ProductionFlow-mobile');
    });

    test('sends no Authorization header without a store', () async {
      http.BaseRequest? sent;
      final api = ApiClient(
        MockClient((request) async {
          sent = request;
          return http.Response('{}', 200);
        }),
        host: 'example.com',
      );

      await api.get('/x', {'q': 'almaty'});

      expect(sent?.headers.containsKey('Authorization'), isFalse);
      expect(sent?.url.queryParameters, {'q': 'almaty'});
    });

    test('cleartext talks http to a host with a port', () async {
      http.BaseRequest? sent;
      final api = ApiClient(
        MockClient((request) async {
          sent = request;
          return http.Response('{}', 200);
        }),
        host: '10.0.2.2:8080',
        cleartext: true,
      );

      await api.get('/api/health');

      expect('${sent?.url}', 'http://10.0.2.2:8080/api/health');
    });

    test('a 204 with no body decodes to null', () async {
      expect(await _answering(204, '').delete('/x'), isNull);
    });
  });

  group('ApiClient error mapping', () {
    test('404 -> NotFoundException', () {
      expect(_answering(404).get('/x'), throwsA(isA<NotFoundException>()));
    });

    test('500 -> ServerException with the status', () {
      expect(
        _answering(503).get('/x'),
        throwsA(
          isA<ServerException>().having((e) => e.statusCode, 'status', 503),
        ),
      );
    });

    test('SocketException -> NoConnectionException', () {
      final api = ApiClient(
        MockClient((_) async => throw const SocketException('no route')),
        host: 'example.com',
      );

      expect(api.get('/x'), throwsA(isA<NoConnectionException>()));
    });

    // testWidgets runs on a fake clock, so the ten seconds pass instantly.
    testWidgets('no answer within the timeout -> NoConnectionException', (
      tester,
    ) async {
      final api = ApiClient(
        // A server that never answers.
        MockClient((_) => Completer<http.Response>().future),
        host: 'example.com',
      );
      Object? error;
      unawaited(
        api
            .get('/x')
            .then<void>(
              (_) {},
              onError: (Object e) {
                error = e;
              },
            ),
      );

      await tester.pump(ApiClient.timeout);

      expect(error, isA<NoConnectionException>());
    });

    test('a 409 carries the API message and its code', () {
      const body =
          '{"error":{"code":"day_not_empty","message":"move the scenes"}}';

      expect(
        _answering(409, body).delete('/x'),
        throwsA(
          isA<ClientErrorException>()
              .having((e) => e.statusCode, 'status', 409)
              .having((e) => e.code, 'code', 'day_not_empty')
              .having((e) => e.message, 'message', 'move the scenes'),
        ),
      );
    });

    test('a 422 names the bad fields instead of the generic message', () {
      const body =
          '{"error":{"code":"validation_failed","message":"some fields are '
          'invalid","fields":{"call_time":"must be HH:MM"}}}';

      expect(
        _answering(422, body).post('/x', {}),
        throwsA(
          isA<ClientErrorException>().having(
            (e) => e.message,
            'message',
            'call_time: must be HH:MM',
          ),
        ),
      );
    });

    test('a 4xx that is not our envelope still has a message', () {
      expect(
        _answering(400, '<html>').get('/x'),
        throwsA(
          isA<ClientErrorException>().having(
            (e) => e.message,
            'message',
            'Request rejected (400)',
          ),
        ),
      );
    });

    test('a 200 that is not JSON -> BadResponseException', () {
      expect(
        _answering(200, '<html>').get('/x'),
        throwsA(isA<BadResponseException>()),
      );
    });

    test('a 200 where 201 is expected -> BadResponseException', () {
      expect(
        _answering(200).post('/x', {}),
        throwsA(isA<BadResponseException>()),
      );
    });
  });

  group('ApiClient 401', () {
    test('a rejected token ends the session (F3)', () async {
      var signedOut = 0;
      final api = ApiClient(
        MockClient((_) async => http.Response('{}', 401)),
        host: 'example.com',
        store: MemorySecureStore('expired'),
        onUnauthorized: () => signedOut++,
      );

      await expectLater(api.get('/x'), throwsA(isA<UnauthorizedException>()));

      expect(signedOut, 1);
    });

    test('a wrong password is a 401 that does not sign anyone out', () async {
      var signedOut = 0;
      final api = ApiClient(
        MockClient((_) async => http.Response('{}', 401)),
        host: 'example.com',
        store: MemorySecureStore(), // signed out: no token to reject
        onUnauthorized: () => signedOut++,
      );

      await expectLater(
        api.post('/login', {}, expect: 200),
        throwsA(isA<UnauthorizedException>()),
      );

      expect(signedOut, 0);
    });
  });
}
