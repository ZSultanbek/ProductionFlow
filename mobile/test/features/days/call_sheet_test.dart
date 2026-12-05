import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/core/api/parse_or_throw.dart';
import 'package:productionflow/features/days/call_sheet.dart';

const _aisha = {'id': 'pt-1', 'display_name': 'Aisha', 'role': 'cast'};
const _daniyar = {'id': 'pt-2', 'display_name': 'Daniyar', 'role': 'crew'};

const _json = <String, dynamic>{
  'id': 'd-1',
  'project': {'id': 'p-1', 'name': 'Dead Air', 'my_role': 'crew'},
  'shoot_date': '2026-10-04',
  'call_time': '07:30',
  'location': 'Kok-Tobe, upper lot',
  'updated_at': '2026-10-01T12:00:00Z',
  'on_set_all_day': [_daniyar],
  'scenes': [
    {
      'id': 's-1',
      'number': '12A',
      'description': 'Rooftop argument, dusk',
      'participants': [_aisha, _daniyar],
    },
    {
      'id': 's-2',
      'number': '13',
      'description': '',
      'participants': [_aisha],
    },
  ],
};

void main() {
  test('fromJson parses the nested project, people and scenes', () {
    final sheet = CallSheet.fromJson(_json);

    expect(sheet.projectName, 'Dead Air');
    expect(sheet.canEdit, isFalse);
    expect(sheet.onSetAllDay.single.displayName, 'Daniyar');
    expect(sheet.scenes.first.number, '12A');
    expect(sheet.scenes.first.participants, hasLength(2));
  });

  test('peopleCount counts a person once, however often they appear', () {
    // Aisha is in two scenes; Daniyar is in a scene and on set all day.
    expect(CallSheet.fromJson(_json).peopleCount, 2);
  });

  test('toJson and fromJson round-trip', () {
    final sheet = CallSheet.fromJson(_json);

    expect(CallSheet.fromJson(sheet.toJson()).toJson(), sheet.toJson());
  });

  test('a wrong type deep inside a scene names the field', () {
    final broken = {
      ..._json,
      'scenes': [
        {'id': 's-1', 'number': 12, 'description': '', 'participants': []},
      ],
    };

    expect(
      () => parseOrThrow('call sheet', () => CallSheet.fromJson(broken)),
      throwsA(
        isA<BadResponseException>().having(
          (e) => e.message,
          'message',
          allOf(contains('call sheet'), contains('"number"')),
        ),
      ),
    );
  });
}
