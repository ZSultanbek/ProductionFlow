import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/features/days/day_draft.dart';
import 'package:productionflow/features/days/schedule_model.dart';

import '../../fakes/fakes.dart';

final _deadAir = FakeProjectRepository.deadAir;
final _nightBus = FakeProjectRepository.nightBus;

DayDraft _draft(int december, String callTime) => DayDraft(
  shootDate: DateTime(2026, 12, december),
  callTime: callTime,
  location: '',
);

void main() {
  late FakeDayRepository repo;
  late ScheduleModel model;

  setUp(() {
    repo = FakeDayRepository();
    model = ScheduleModel(repo);
  });

  // show() starts the load without awaiting it; the fake answers in
  // microtasks, so one event-loop turn is enough.
  Future<void> show(dynamic project) async {
    model.show(project);
    await Future<void>.delayed(Duration.zero);
  }

  test('show loads the days of that project', () async {
    await show(_deadAir);

    expect(model.items.map((d) => d.id), ['d-1', 'd-2', 'd-3']);
    expect(model.loading, isFalse);
  });

  test('choosing another project replaces the list', () async {
    await show(_deadAir);
    await show(_nightBus);

    expect(model.items.single.location, 'Sayran bus station');
  });

  test('no project: nothing to show and nothing loading', () async {
    await show(_deadAir);
    await show(null);

    expect(model.items, isEmpty);
    expect(model.loading, isFalse);
  });

  test('a failed load keeps the error for the screen', () async {
    repo.error = const NoConnectionException();

    await show(_deadAir);

    expect(model.error, isA<NoConnectionException>());
    expect(model.items, isEmpty);
  });

  test('create puts the saved day where the server would: by date, then '
      'by call time', () async {
    await show(_deadAir);

    await model.create(_deadAir.id, _draft(11, '06:00'));
    await model.create(_deadAir.id, _draft(1, '10:00'));

    expect(model.items.map((d) => d.id), [
      'd-new-2', // 1 Dec
      'd-1', // 8 Dec
      'd-new-1', // 11 Dec 06:00, before d-2 at 09:00
      'd-2',
      'd-3',
    ]);
    expect(model.saving, isFalse);
  });

  test('a day created in another project does not join this list', () async {
    await show(_deadAir);

    final saved = await model.create(_nightBus.id, _draft(25, '08:00'));

    expect(saved?.projectId, _nightBus.id);
    expect(model.items, hasLength(3));
  });

  test('a failed create changes nothing and keeps the reason', () async {
    await show(_deadAir);
    repo.error = const ServerException(500);

    final saved = await model.create(_deadAir.id, _draft(25, '08:00'));

    expect(saved, isNull);
    expect(model.saveError, isA<ServerException>());
    expect(model.items, hasLength(3));
  });

  test('a moved day takes its new place in the order', () async {
    await show(_deadAir);
    final first = model.items.first; // 8 Dec

    model.replace(first.copyWith(shootDate: DateTime(2026, 12, 20)));

    expect(model.items.map((d) => d.id), ['d-2', 'd-3', 'd-1']);
  });

  test('delete removes an empty day', () async {
    await show(_deadAir);

    final deleted = await model.delete('d-2');

    expect(deleted, isTrue);
    expect(model.items.map((d) => d.id), ['d-1', 'd-3']);
    expect(model.deleting, isEmpty);
  });

  test('a day with scenes is refused: it stays, with the reason', () async {
    await show(_deadAir);

    final deleted = await model.delete('d-1');

    expect(deleted, isFalse);
    expect(
      model.deleteError,
      isA<ClientErrorException>().having(
        (e) => e.code,
        'code',
        'day_not_empty',
      ),
    );
    expect(model.items, hasLength(3));
  });

  test('deleting a day somebody already deleted just removes it', () async {
    await show(_deadAir);
    await repo.delete('d-2'); // on another phone

    final deleted = await model.delete('d-2');

    expect(deleted, isTrue);
    expect(model.deleteError, isNull);
    expect(model.items.map((d) => d.id), ['d-1', 'd-3']);
  });
}
