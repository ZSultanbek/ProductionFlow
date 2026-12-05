import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:productionflow/core/api/api_client.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/features/days/day_draft.dart';
import 'package:productionflow/features/days/http_day_repository.dart';

const _day =
    '{"id":"d-1","project_id":"p-1","shoot_date":"2026-10-04",'
    '"call_time":"07:30","location":"Kok-Tobe","scene_count":0,'
    '"updated_at":"2026-10-01T12:00:00Z"}';

HttpDayRepository _repo(MockClientHandler handler) =>
    HttpDayRepository(ApiClient(MockClient(handler), host: 'example.com'));

void main() {
  test('getAll asks for the project and reads the data envelope', () async {
    late Uri asked;
    final repo = _repo((request) async {
      asked = request.url;
      return http.Response('{"data":[$_day],"next_cursor":null}', 200);
    });

    final days = await repo.getAll('p-1');

    expect(asked.path, '/api/projects/p-1/days');
    expect(days.single.location, 'Kok-Tobe');
  });

  test('create posts the draft and returns the saved day', () async {
    late http.Request sent;
    final repo = _repo((request) async {
      sent = request;
      return http.Response(_day, 201);
    });

    final saved = await repo.create(
      'p-1',
      DayDraft(
        shootDate: DateTime(2026, 10, 4),
        callTime: '07:30',
        location: 'Kok-Tobe',
      ),
    );

    expect(sent.method, 'POST');
    expect(sent.url.path, '/api/projects/p-1/days');
    expect(jsonDecode(sent.body), {
      'shoot_date': '2026-10-04',
      'call_time': '07:30',
      'location': 'Kok-Tobe',
    });
    expect(saved.id, 'd-1');
  });

  test('delete sends DELETE and accepts 204 with no body', () async {
    late http.Request sent;
    final repo = _repo((request) async {
      sent = request;
      return http.Response('', 204);
    });

    await repo.delete('d-1');

    expect(sent.method, 'DELETE');
    expect(sent.url.path, '/api/days/d-1');
  });

  test('deleting a day that is not empty is a 409 with its code', () {
    final repo = _repo(
      (_) async => http.Response(
        '{"error":{"code":"day_not_empty","message":"move them first"}}',
        409,
      ),
    );

    expect(
      repo.delete('d-1'),
      throwsA(
        isA<ClientErrorException>()
            .having((e) => e.statusCode, 'statusCode', 409)
            .having((e) => e.code, 'code', 'day_not_empty'),
      ),
    );
  });

  test('preview and apply post the same move; apply adds the token', () async {
    final sent = <http.Request>[];
    final repo = _repo((request) async {
      sent.add(request);
      return http.Response(
        request.url.path.endsWith('preview')
            ? '{"preview_token":"tok","affected":{"scenes":[],'
                  '"participants":[]},"will_notify_count":0}'
            : '{"shooting_day":$_day,"notified_count":0}',
        200,
      );
    });
    final to = DayDraft(
      shootDate: DateTime(2026, 10, 6),
      callTime: '08:00',
      location: 'Kok-Tobe',
    );

    final preview = await repo.previewMove('d-1', to);
    final moved = await repo.applyMove('d-1', to, preview.token);

    final move = {
      'kind': 'move_shooting_day',
      'shooting_day_id': 'd-1',
      'to': {
        'shoot_date': '2026-10-06',
        'call_time': '08:00',
        'location': 'Kok-Tobe',
      },
    };
    expect(sent[0].url.path, '/api/changes/preview');
    expect(jsonDecode(sent[0].body), move);
    expect(sent[1].url.path, '/api/changes/apply');
    expect(jsonDecode(sent[1].body), {...move, 'preview_token': 'tok'});
    expect(moved.id, 'd-1');
  });

  test('a stale preview is a 409 with its code', () {
    final repo = _repo(
      (_) async => http.Response(
        '{"error":{"code":"preview_stale","message":"preview again"}}',
        409,
      ),
    );

    expect(
      repo.applyMove(
        'd-1',
        DayDraft(
          shootDate: DateTime(2026, 10, 6),
          callTime: '08:00',
          location: '',
        ),
        'tok',
      ),
      throwsA(
        isA<ClientErrorException>().having(
          (e) => e.code,
          'code',
          'preview_stale',
        ),
      ),
    );
  });

  test('a call sheet that is gone is a NotFoundException', () {
    final repo = _repo(
      (_) async => http.Response(
        '{"error":{"code":"day_not_found","message":"no such day"}}',
        404,
      ),
    );

    expect(repo.getById('d-9'), throwsA(isA<NotFoundException>()));
  });
}
