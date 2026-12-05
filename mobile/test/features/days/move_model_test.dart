import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/features/days/day_draft.dart';
import 'package:productionflow/features/days/move_model.dart';
import 'package:productionflow/features/days/shooting_day.dart';

import '../../fakes/fakes.dart';

void main() {
  late FakeDayRepository repo;
  late ShootingDay day;

  setUp(() async {
    repo = FakeDayRepository();
    day = (await repo.getAll('p-dead-air')).first; // 8 Dec, 07:30, 2 scenes
  });

  MoveModel move({int december = 10, String callTime = '08:00'}) {
    final model = MoveModel(
      repo,
      day,
      DayDraft(
        shootDate: DateTime(2026, 12, december),
        callTime: callTime,
        location: day.location,
      ),
    );
    addTearDown(model.dispose);
    return model;
  }

  test('changes lists only the fields that differ', () {
    expect(move().changes, [
      'Date: Tue, 8 Dec 2026 → Thu, 10 Dec 2026',
      'Call time: 07:30 → 08:00',
    ]);
    expect(move(december: 8).changes, ['Call time: 07:30 → 08:00']);
  });

  test('load shows who the move affects and writes nothing', () async {
    final model = move();

    await model.load();

    expect(model.preview?.people.map((p) => p.displayName), [
      'Daniyar',
      'Aisha',
    ]);
    expect(model.preview?.willNotifyCount, 2);
    expect((await repo.getAll('p-dead-air')).first.callTime, '07:30');
  });

  test('apply moves the day and returns the server answer', () async {
    final model = move();
    await model.load();

    final moved = await model.apply();

    expect(moved?.shootDate, DateTime(2026, 12, 10));
    expect(moved?.callTime, '08:00');
    expect(model.applying, isFalse);
    expect(
      (await repo.getAll('p-dead-air')).map((d) => d.callTime),
      contains('08:00'),
    );
  });

  test('a stale preview writes nothing, previews again and says so', () async {
    final model = move();
    await model.load();
    final first = model.preview?.token;
    repo.stalePreviews = true; // somebody changed the day meanwhile

    final moved = await model.apply();

    expect(moved, isNull);
    expect(model.refreshed, isTrue);
    expect(model.preview?.token, isNot(first));
    expect(model.applyError, isNull);

    // Confirming the new preview goes through.
    expect((await model.apply())?.callTime, '08:00');
    expect(model.refreshed, isFalse);
  });

  test(
    'offline at the confirmation: the reason is kept, nothing moved',
    () async {
      final model = move();
      await model.load();
      repo.error = const NoConnectionException();

      final moved = await model.apply();

      expect(moved, isNull);
      expect(model.applyError, isA<NoConnectionException>());
      expect(model.refreshed, isFalse);
    },
  );

  test('a move to where the day already is is refused by the API', () async {
    final model = move(december: 8, callTime: '07:30');

    await model.load();

    expect(
      model.error,
      isA<ClientErrorException>().having((e) => e.code, 'code', 'no_change'),
    );
  });
}
