import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/core/backend.dart';
import 'package:productionflow/features/places/place_page.dart';

import 'support/fake_backend.dart';
import 'support/fake_places.dart';
import 'support/pump.dart';

// Finding a location on OpenStreetMap, ported from mobile/: the Places tab,
// one place's page, and the picker on the Location field.

Future<void> search(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField).last, text);
  await tester.testTextInput.receiveAction(TextInputAction.search);
  await tester.pumpAndSettle();
}

void main() {
  late FakeBackend backend;
  late FakePlaces places;

  setUp(() {
    backend = FakeBackend();
    places = FakePlaces()..places.addAll([kokTobe, centralPark]);
  });

  testWidgets('the tab suggests searches, then lists what it finds', (tester) async {
    usePhoneSurface(tester);
    await pumpApp(tester, backend: backend, session: madinaSession, location: '/app/places', places: places);

    expect(find.text('Find somewhere to shoot'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'Kok-Tobe'), findsOneWidget);

    await search(tester, 'kok');

    expect(places.asked, ['kok']);
    expect(find.text('Kok-Tobe'), findsOneWidget);
    expect(find.text('Peak · Medeu District, Almaty, Kazakhstan'), findsOneWidget);
    expect(find.text('Central Park'), findsNothing);
  });

  testWidgets('a suggestion is one tap', (tester) async {
    usePhoneSurface(tester);
    await pumpApp(tester, backend: backend, session: madinaSession, location: '/app/places', places: places);

    await tester.tap(find.widgetWithText(ActionChip, 'Kok-Tobe'));
    await tester.pumpAndSettle();

    expect(places.asked, ['Kok-Tobe']);
    expect(find.text('Peak · Medeu District, Almaty, Kazakhstan'), findsOneWidget);
  });

  testWidgets('nothing found, and offline, both say so with a way on', (tester) async {
    usePhoneSurface(tester);
    await pumpApp(tester, backend: backend, session: madinaSession, location: '/app/places', places: places);

    await search(tester, 'zzz');
    expect(find.text('Nothing found for "zzz". Try a shorter name, or the street.'), findsOneWidget);

    places.error = const ApiException.network();
    await search(tester, 'kok');
    expect(find.text('Try again'), findsOneWidget);

    places.error = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Kok-Tobe'), findsOneWidget);
  });

  testWidgets('a place shows the days planned there, and a producer plans another', (tester) async {
    usePhoneSurface(tester);
    final project = backend.addProject('Dead Air');
    backend.addDay(project.id, '2026-11-02', '07:30', 'Kok-Tobe, Almaty — upper lot');
    backend.addDay(project.id, '2026-11-03', '06:00', 'Studio B');
    await pumpApp(tester, backend: backend, session: madinaSession, location: '/app/places', places: places);

    await search(tester, 'kok');
    await tester.tap(find.text('Kok-Tobe'));
    await tester.pumpAndSettle();

    expect(find.byType(PlacePage), findsOneWidget);
    expect(find.text('PEAK'), findsOneWidget);
    expect(find.text('Open in OpenStreetMap'), findsOneWidget);
    // Only the day at Kok-Tobe, not the one in the studio.
    expect(find.text('Mon 2 Nov · call 07:30'), findsOneWidget);
    expect(find.text('Tue 3 Nov · call 06:00'), findsNothing);

    await tester.tap(find.text('Plan a shooting day here'));
    await tester.pumpAndSettle();

    // The usual form, with the place already in it.
    expect(find.widgetWithText(TextField, 'Kok-Tobe, Almaty'), findsOneWidget);
    await tester.tap(find.text('Pick a date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Add day'));
    await tester.pumpAndSettle();

    expect(backend.dayList.last.location, 'Kok-Tobe, Almaty');
    expect(find.text('Planned for Mon 2 Nov in Dead Air'), findsOneWidget);
  });

  testWidgets('crew see a place but cannot plan a day there', (tester) async {
    usePhoneSurface(tester);
    backend.addProject('Dead Air', role: 'crew');
    await pumpApp(tester, backend: backend, session: madinaSession, location: '/app/places', places: places);

    await search(tester, 'kok');
    await tester.tap(find.text('Kok-Tobe'));
    await tester.pumpAndSettle();

    expect(find.text('Open in OpenStreetMap'), findsOneWidget);
    expect(find.text('Plan a shooting day here'), findsNothing);
  });

  testWidgets('the Location field of a new day can be filled from the map', (tester) async {
    usePhoneSurface(tester);
    final project = backend.addProject('Dead Air');
    await pumpApp(tester, backend: backend, session: madinaSession, location: '/app/projects/${project.id}', places: places);

    await tester.tap(find.text('Add shooting day'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Search the map'));
    await tester.pumpAndSettle();

    expect(find.text('Find a location'), findsOneWidget);
    await search(tester, 'park');
    await tester.tap(find.text('Use'));
    await tester.pumpAndSettle();

    expect(find.text('Find a location'), findsNothing);
    expect(find.widgetWithText(TextField, 'Central Park, Almaty'), findsOneWidget);
  });
}
