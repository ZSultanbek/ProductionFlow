import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/core/api/parse_or_throw.dart';
import 'package:productionflow/features/days/move_preview.dart';

// The answer of POST /api/changes/preview, as docs/api.md gives it.
const _json = <String, dynamic>{
  'preview_token': 'opaque',
  'expires_at': '2026-10-01T12:10:00Z',
  'change': {'kind': 'move_shooting_day', 'shooting_day_id': 'd-1'},
  'affected': {
    'scenes': [
      {'id': 's-1', 'number': '12A', 'description': 'Rooftop argument, dusk'},
      {'id': 's-2', 'number': '13', 'description': ''},
    ],
    'participants': [
      {
        'id': 'pt-1',
        'display_name': 'Daniyar',
        'role': 'crew',
        'has_account': true,
        'via': {'day': true, 'scene_numbers': <String>[]},
      },
      {
        'id': 'pt-2',
        'display_name': 'Aisha',
        'role': 'cast',
        'has_account': true,
        'via': {
          'day': false,
          'scene_numbers': ['12A', '13'],
        },
      },
      {
        'id': 'pt-3',
        'display_name': 'Ruslan',
        'role': 'crew',
        'has_account': false,
        'via': {
          'day': true,
          'scene_numbers': ['13'],
        },
      },
    ],
  },
  'will_notify_count': 2,
};

void main() {
  test('fromJson reads the token, the scenes and the people', () {
    final preview = MovePreview.fromJson(_json);

    expect(preview.token, 'opaque');
    expect(preview.scenes.map((s) => s.number), ['12A', '13']);
    expect(preview.scenes.first.participants, isEmpty); // only named here
    expect(preview.people, hasLength(3));
    expect(preview.willNotifyCount, 2);
  });

  test('reason says every way a person is affected, once', () {
    final people = MovePreview.fromJson(_json).people;

    expect(people[0].reason, 'on set all day');
    expect(people[1].reason, 'scenes 12A, 13');
    expect(
      people[2].reason,
      'on set all day · scene 13 · no account, tell them yourself',
    );
  });

  test('toJson and fromJson round-trip', () {
    final preview = MovePreview.fromJson(_json);

    expect(MovePreview.fromJson(preview.toJson()).toJson(), preview.toJson());
  });

  test('a person without "via" is a BadResponseException naming it', () {
    final broken = {
      ..._json,
      'affected': {
        'scenes': <dynamic>[],
        'participants': [
          {
            'id': 'pt-1',
            'display_name': 'Daniyar',
            'role': 'crew',
            'has_account': true,
          },
        ],
      },
    };

    expect(
      () => parseOrThrow('move preview', () => MovePreview.fromJson(broken)),
      throwsA(
        isA<BadResponseException>().having(
          (e) => e.message,
          'message',
          allOf(contains('move preview'), contains('"via"')),
        ),
      ),
    );
  });
}
