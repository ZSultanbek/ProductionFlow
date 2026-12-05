import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/features/days/day_form_screen.dart';
import 'package:productionflow/features/days/day_screen.dart';
import 'package:productionflow/features/places/place_screen.dart';

import '../../fakes/fakes.dart';
import '../../fakes/test_models.dart';

Future<TestModels> _openPlace(
  WidgetTester tester, {
  FakeProjectRepository? projectRepo,
}) async {
  final models = await pumpSignedIn(tester, projectRepo: projectRepo);
  await tester.tap(find.text('Locations'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Kok-Tobe Park'));
  await tester.pumpAndSettle();
  return models;
}

void main() {
  testWidgets('a tap on a result opens the place', (tester) async {
    await _openPlace(tester);

    expect(find.byType(PlaceScreen), findsOneWidget);
    expect(find.text('Almaty, Kazakhstan'), findsOneWidget);
    expect(find.text('Open in OpenStreetMap'), findsOneWidget);
  });

  testWidgets('Plan a shooting day here opens the form with the place as '
      'the location', (tester) async {
    await _openPlace(tester);

    await tester.tap(find.text('Plan a shooting day here'));
    await tester.pumpAndSettle();

    expect(find.byType(DayFormScreen), findsOneWidget);
    expect(find.text('Kok-Tobe Park, Almaty'), findsOneWidget);
  });

  testWidgets('the place shows the days of the project planned there, and '
      'a tap opens the call sheet', (tester) async {
    await _openPlace(tester);

    expect(find.text('Planned here in Dead Air'), findsOneWidget);
    expect(find.text('Tue, 8 Dec 2026'), findsOneWidget);
    expect(find.text('Fri, 11 Dec 2026'), findsNothing); // Panfilov Park

    await tester.tap(find.text('Tue, 8 Dec 2026'));
    await tester.pumpAndSettle();
    expect(find.byType(DayScreen), findsOneWidget);
  });

  testWidgets('a place with no days says so', (tester) async {
    final models = await pumpSignedIn(tester);
    await models.settings.setProject('p-night-bus'); // one day, at Sayran
    await tester.pumpAndSettle();
    await tester.tap(find.text('Locations'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kok-Tobe Park'));
    await tester.pumpAndSettle();

    expect(find.text('Planned here in Night Bus'), findsOneWidget);
    expect(find.text('No shooting days planned here yet.'), findsOneWidget);
  });

  testWidgets('someone who produces no project is not offered to plan', (
    tester,
  ) async {
    await _openPlace(
      tester,
      projectRepo: FakeProjectRepository(
        projects: [FakeProjectRepository.nightBus],
      ),
    );

    expect(find.text('Plan a shooting day here'), findsNothing);
  });
}
