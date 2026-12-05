import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/core/api/parse_or_throw.dart';
import 'package:productionflow/features/days/day_draft.dart';
import 'package:productionflow/features/days/shooting_day.dart';

const _json = <String, dynamic>{
  'id': 'd-1',
  'project_id': 'p-1',
  'shoot_date': '2026-10-04',
  'call_time': '07:30',
  'location': 'Kok-Tobe, upper lot',
  'scene_count': 3,
  'updated_at': '2026-10-01T12:00:00Z',
};

void main() {
  test('fromJson: the date is a calendar date, the call time stays text', () {
    final day = ShootingDay.fromJson(_json);

    expect(day.shootDate, DateTime(2026, 10, 4));
    expect(day.callTime, '07:30');
    expect(day.updatedAt, DateTime.utc(2026, 10, 1, 12));
  });

  test('a count sent as 3.0 is still 3 (R14)', () {
    final day = ShootingDay.fromJson({..._json, 'scene_count': 3.0});

    expect(day.sceneCount, 3);
  });

  test('summary leaves an unknown location out and counts scenes', () {
    final day = ShootingDay.fromJson(_json);

    expect(day.summary, 'Call 07:30 · Kok-Tobe, upper lot · 3 scenes');
    expect(
      day.copyWith(location: '', sceneCount: 1).summary,
      'Call 07:30 · 1 scene',
    );
  });

  test('toJson and fromJson round-trip', () {
    final day = ShootingDay.fromJson(_json);

    expect(ShootingDay.fromJson(day.toJson()).toJson(), day.toJson());
    expect(day.toJson()['shoot_date'], '2026-10-04');
  });

  test('a bad date is a BadResponseException naming the field', () {
    expect(
      () => parseOrThrow(
        'shooting day',
        () => ShootingDay.fromJson({..._json, 'shoot_date': '04.10.2026'}),
      ),
      throwsA(
        isA<BadResponseException>().having(
          (e) => e.message,
          'message',
          contains('"shoot_date"'),
        ),
      ),
    );
  });

  test('a draft is sent the way the API reads it', () {
    final draft = DayDraft(
      shootDate: DateTime(2026, 3, 4),
      callTime: '06:05',
      location: 'Panfilov Park',
    );

    expect(draft.toJson(), {
      'shoot_date': '2026-03-04',
      'call_time': '06:05',
      'location': 'Panfilov Park',
    });
  });
}
