import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/core/widgets/stale_banner.dart';
import 'package:productionflow/features/places/places_model.dart';
import 'package:productionflow/features/places/places_screen.dart';
import 'package:provider/provider.dart';

import '../../fakes/fakes.dart';

Future<void> _pump(
  WidgetTester tester,
  FakePlaceRepository repo, {
  double width = 400,
}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => PlacesModel(repo)..search(PlacesModel.startQuery),
      child: const MaterialApp(home: PlacesScreen()),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('data: the tab opens with places already listed', (tester) async {
    await _pump(tester, FakePlaceRepository());

    expect(find.text('Kok-Tobe Park'), findsOneWidget);
    expect(find.text('park · Almaty, Kazakhstan'), findsNWidgets(2));
    expect(find.byType(StaleBanner), findsNothing);
  });

  testWidgets('F6: a list under 600 px, a grid of cards from 600 px', (
    tester,
  ) async {
    final repo = FakePlaceRepository();

    await _pump(tester, repo, width: 599);
    expect(find.byType(GridView), findsNothing);
    expect(find.byType(Card), findsNothing);

    await _pump(tester, repo, width: 600);
    expect(find.byType(GridView), findsOneWidget);
    expect(find.byType(Card), findsWidgets);
  });

  testWidgets('F4: typing searches after a pause, with one request', (
    tester,
  ) async {
    final repo = FakePlaceRepository();
    await _pump(tester, repo);

    await tester.enterText(find.byType(TextField), 'me');
    await tester.enterText(find.byType(TextField), 'medeu');
    await tester.pump(const Duration(milliseconds: 399));
    expect(repo.searches, ['Almaty']); // still waiting for the pause

    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();

    expect(repo.searches, ['Almaty', 'medeu']);
    expect(find.text('Medeu'), findsOneWidget);
    expect(find.text('Kok-Tobe Park'), findsNothing);
  });

  testWidgets('empty: says what was not found and offers the way back', (
    tester,
  ) async {
    await _pump(tester, FakePlaceRepository());

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(find.text('Nothing found for "zzz".'), findsOneWidget);

    await tester.tap(find.text('Show Almaty'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Kok-Tobe Park'), findsOneWidget);
  });

  testWidgets('F10: a list from the cache carries the stale banner', (
    tester,
  ) async {
    final repo = FakePlaceRepository(stale: true);
    await _pump(tester, repo);

    expect(find.byType(StaleBanner), findsOneWidget);
    expect(find.text('Kok-Tobe Park'), findsOneWidget);

    repo.stale = false; // the connection is back
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(StaleBanner), findsNothing);
  });

  testWidgets('error: offline with no cache says so, with Retry', (
    tester,
  ) async {
    await _pump(
      tester,
      FakePlaceRepository(error: const NoConnectionException()),
    );

    expect(find.text('You are offline'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });
}
