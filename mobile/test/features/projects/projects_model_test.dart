import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/features/projects/projects_model.dart';

import '../../fakes/fakes.dart';

void main() {
  late FakeProjectRepository repo;
  late ProjectsModel model;

  setUp(() {
    repo = FakeProjectRepository();
    model = ProjectsModel(repo);
  });

  test('load fills the list', () async {
    await model.load();

    expect(model.items.map((p) => p.name), ['Dead Air', 'Night Bus']);
    expect(model.loading, isFalse);
    expect(model.error, isNull);
  });

  test('a failed load keeps the error for the screen', () async {
    repo.error = const ServerException(503);

    await model.load();

    expect(model.error, isA<ServerException>());
    expect(model.items, isEmpty);
    expect(model.loading, isFalse);
  });

  test('create puts the server answer first in the list', () async {
    await model.load();

    final created = await model.create('Second Unit');

    expect(created?.name, 'Second Unit');
    expect(model.items.first.name, 'Second Unit');
    expect(model.items, hasLength(3));
    expect(model.saving, isFalse);
  });

  test('a failed create changes nothing and keeps the reason', () async {
    await model.load();
    repo.error = const NoConnectionException();

    final created = await model.create('Second Unit');

    expect(created, isNull);
    expect(model.saveError, isA<NoConnectionException>());
    expect(model.items, hasLength(2));
  });

  test('pick: the remembered project, else the newest, else none', () async {
    expect(model.pick('p-night-bus'), isNull);
    await model.load();

    expect(model.pick('p-night-bus')?.name, 'Night Bus');
    expect(model.pick('gone')?.name, 'Dead Air');
    expect(model.pick(null)?.name, 'Dead Air');
  });

  test('clear wins over a load that is still in flight', () async {
    final slow = ProjectsModel(
      FakeProjectRepository(delay: const Duration(milliseconds: 1)),
    );

    final loading = slow.load();
    slow.clear(); // signed out before the answer came
    await loading;

    expect(slow.items, isEmpty);
    expect(slow.loading, isFalse);
  });
}
