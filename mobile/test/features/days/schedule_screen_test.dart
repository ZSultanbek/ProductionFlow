import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/features/projects/project.dart';

import '../../fakes/fakes.dart';
import '../../fakes/test_models.dart';

final _delete = find.byTooltip('Delete this day');

void main() {
  testWidgets('data: the days of the chosen project, in order', (tester) async {
    await pumpSignedIn(tester);

    expect(find.text('Tue, 8 Dec 2026'), findsOneWidget);
    expect(
      find.text('Call 07:30 · Kok-Tobe Park, Almaty, upper lot · 2 scenes'),
      findsOneWidget,
    );
    expect(find.text('Call 06:45 · 0 scenes'), findsOneWidget);
  });

  testWidgets('empty: a producer is offered to plan the first day', (
    tester,
  ) async {
    final fresh = Project(
      id: 'p-fresh',
      name: 'Second Unit',
      myRole: 'producer',
      createdAt: DateTime.utc(2026, 12, 1),
    );
    await pumpSignedIn(
      tester,
      projectRepo: FakeProjectRepository(projects: [fresh]),
    );

    expect(find.text('No shooting days yet.'), findsOneWidget);
    expect(find.text('Plan the first day'), findsOneWidget);
  });

  testWidgets('first launch: no project yet, and the way to make one', (
    tester,
  ) async {
    await pumpSignedIn(
      tester,
      projectRepo: FakeProjectRepository(projects: []),
    );

    expect(find.text('Create your first project'), findsOneWidget);
  });

  testWidgets('error: offline says so, and Retry loads', (tester) async {
    final dayRepo = FakeDayRepository(error: const NoConnectionException());
    await pumpSignedIn(tester, dayRepo: dayRepo);

    expect(find.text('You are offline'), findsOneWidget);

    dayRepo.error = null;
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Tue, 8 Dec 2026'), findsOneWidget);
  });

  testWidgets('delete asks first: Cancel keeps the day, Delete removes it', (
    tester,
  ) async {
    final models = await pumpSignedIn(tester);

    await tester.tap(_delete.at(1)); // Fri, 11 Dec: an empty day
    await tester.pumpAndSettle();
    expect(find.text('Delete this day?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(models.schedule.items, hasLength(3));

    await tester.tap(_delete.at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Fri, 11 Dec 2026'), findsNothing);
    expect(models.schedule.items, hasLength(2));
  });

  testWidgets('a day with scenes is not deleted, and the reason is shown', (
    tester,
  ) async {
    final models = await pumpSignedIn(tester);

    await tester.tap(_delete.first); // Tue, 8 Dec: two scenes
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('still has scenes or people'), findsOneWidget);
    expect(models.schedule.items, hasLength(3));
  });

  testWidgets('crew can read the schedule but not add or delete', (
    tester,
  ) async {
    final models = await pumpSignedIn(tester);

    await models.settings.setProject('p-night-bus');
    await tester.pumpAndSettle(); // the FAB animates out

    expect(find.text('Sun, 20 Dec 2026'), findsOneWidget);
    expect(find.text('Add day'), findsNothing);
    expect(_delete, findsNothing);
  });
}
