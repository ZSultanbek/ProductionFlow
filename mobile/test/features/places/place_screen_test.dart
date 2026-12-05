import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/features/days/day_form_screen.dart';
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
