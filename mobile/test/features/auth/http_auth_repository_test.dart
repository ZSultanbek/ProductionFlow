import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:productionflow/core/api/api_client.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/features/auth/http_auth_repository.dart';

const _session =
    '{"token":"t0ken","expires_at":"2026-11-09T09:00:00Z","user":'
    '{"id":"u-1","email":"madina@example.kz","display_name":"Madina"}}';

HttpAuthRepository _repo(MockClientHandler handler) =>
    HttpAuthRepository(ApiClient(MockClient(handler), host: 'example.com'));

void main() {
  test('login posts the credentials and parses the session', () async {
    late http.Request sent;
    final repo = _repo((request) async {
      sent = request;
      return http.Response(_session, 200);
    });

    final session = await repo.login('madina@example.kz', 'correct horse');

    expect(sent.method, 'POST');
    expect(sent.url.path, '/api/auth/login');
    expect(jsonDecode(sent.body), {
      'email': 'madina@example.kz',
      'password': 'correct horse',
    });
    expect(session.token, 't0ken');
  });

  test('a wrong password is an UnauthorizedException', () {
    final repo = _repo(
      (_) async => http.Response(
        '{"error":{"code":"invalid_credentials","message":"no"}}',
        401,
      ),
    );

    expect(
      repo.login('madina@example.kz', 'nope'),
      throwsA(isA<UnauthorizedException>()),
    );
  });

  test('register expects 201 and sends the name as display_name', () async {
    late http.Request sent;
    final repo = _repo((request) async {
      sent = request;
      return http.Response(_session, 201);
    });

    await repo.register('Madina', 'madina@example.kz', 'correct horse');

    expect(sent.url.path, '/api/auth/register');
    expect((jsonDecode(sent.body) as Map)['display_name'], 'Madina');
  });

  test('me reads the user out of its envelope', () async {
    final repo = _repo(
      (_) async => http.Response(
        '{"user":{"id":"u-1","email":"m@example.kz","display_name":"Madina"}}',
        200,
      ),
    );

    expect((await repo.me()).displayName, 'Madina');
  });

  test('a body of the wrong shape is a BadResponseException', () {
    final repo = _repo((_) async => http.Response('[]', 200));

    expect(repo.me(), throwsA(isA<BadResponseException>()));
  });
}
