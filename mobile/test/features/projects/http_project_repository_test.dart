import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:productionflow/core/api/api_client.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/features/projects/http_project_repository.dart';

const _project =
    '{"id":"p-1","name":"Dead Air","my_role":"producer","invite_code":null,'
    '"invite_url":null,"created_at":"2026-11-02T09:00:00Z"}';

HttpProjectRepository _repo(MockClientHandler handler) =>
    HttpProjectRepository(ApiClient(MockClient(handler), host: 'example.com'));

void main() {
  test('getAll reads the list out of its data envelope', () async {
    late Uri asked;
    final repo = _repo((request) async {
      asked = request.url;
      return http.Response('{"data":[$_project],"next_cursor":null}', 200);
    });

    final projects = await repo.getAll();

    expect(asked.path, '/api/projects');
    expect(projects.single.name, 'Dead Air');
  });

  test('create posts the name and returns what the server answered', () async {
    late http.Request sent;
    final repo = _repo((request) async {
      sent = request;
      return http.Response(_project, 201);
    });

    final created = await repo.create('Dead Air');

    expect(sent.method, 'POST');
    expect(jsonDecode(sent.body), {'name': 'Dead Air'});
    expect(created.id, 'p-1');
  });

  test('a list that is not a list is a BadResponseException', () {
    final repo = _repo((_) async => http.Response('{"data":{}}', 200));

    expect(repo.getAll(), throwsA(isA<BadResponseException>()));
  });
}
