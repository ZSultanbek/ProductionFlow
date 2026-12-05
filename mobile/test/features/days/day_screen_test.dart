import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/features/days/day_detail_model.dart';
import 'package:productionflow/features/days/day_screen.dart';
import 'package:provider/provider.dart';

import '../../fakes/fakes.dart';

Future<void> _pump(
  WidgetTester tester,
  String dayId, {
  double width = 400,
}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => DayDetailModel(FakeDayRepository(), dayId)..load(),
      child: const MaterialApp(home: DayScreen()),
    ),
  );
  await tester.pump();
}

double _left(WidgetTester tester, String text) =>
    tester.getTopLeft(find.text(text)).dx;

void main() {
  testWidgets('the call sheet lists the day, its people and its scenes', (
    tester,
  ) async {
    await _pump(tester, 'd-1');

    expect(find.text('Tue, 8 Dec 2026'), findsOneWidget);
    expect(find.text('Call time 07:30'), findsOneWidget);
    expect(find.text('2 people needed'), findsOneWidget);
    expect(find.text('Rooftop argument, dusk'), findsOneWidget);
    expect(find.text('Aisha, Daniyar'), findsOneWidget);
  });

  testWidgets('an empty day says so instead of showing blank lists', (
    tester,
  ) async {
    await _pump(tester, 'd-3');

    expect(find.text('Location not set yet'), findsOneWidget);
    expect(find.text('No scenes are scheduled on this day.'), findsOneWidget);
    expect(find.text('Nobody is on set for the whole day.'), findsOneWidget);
  });

  testWidgets('F6: one column under 600 px, the scenes beside the day from '
      '600 px', (tester) async {
    await _pump(tester, 'd-1', width: 599);
    expect(_left(tester, 'Scenes'), _left(tester, 'On set all day'));

    await _pump(tester, 'd-1', width: 600);
    expect(
      _left(tester, 'Scenes') - _left(tester, 'On set all day'),
      300, // half of the width: the second column
    );
  });

  testWidgets('a day that is gone says so and offers the way back (F11)', (
    tester,
  ) async {
    await _pump(tester, 'd-404');

    expect(find.text('This is gone'), findsOneWidget);
    expect(find.text('Go back'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
  });
}
