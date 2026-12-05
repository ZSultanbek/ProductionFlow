import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/features/days/day_form_screen.dart';

import '../../fakes/test_models.dart';

Future<TestModels> _openForm(WidgetTester tester) async {
  final models = await pumpSignedIn(tester);
  await tester.tap(find.text('Add day'));
  await tester.pumpAndSettle();
  return models;
}

void main() {
  testWidgets('Save with nothing chosen is refused beside the fields', (
    tester,
  ) async {
    final models = await _openForm(tester);

    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(find.text('Choose the date'), findsOneWidget);
    expect(find.text('Choose the call time'), findsOneWidget);
    expect(models.schedule.items, hasLength(3));
  });

  testWidgets('date and time come from the pickers; Save returns to the '
      'schedule with the new day', (tester) async {
    final models = await _openForm(tester);

    await tester.tap(find.widgetWithText(TextFormField, 'Date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK')); // the date picker starts on today
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextFormField, 'Call time'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK')); // the time picker starts on 07:00
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Location (optional)'),
      'Panfilov Park',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.byType(DayFormScreen), findsNothing);
    expect(models.schedule.items, hasLength(4));
    expect(find.text('Call 07:00 · Panfilov Park · 0 scenes'), findsOneWidget);
  });

  testWidgets('Back with unsaved input asks before discarding (R27)', (
    tester,
  ) async {
    await _openForm(tester);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Location (optional)'),
      'Panfilov Park',
    );
    await tester.pump(); // PopScope.canPop rebuilds with the dirty form

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Discard your changes?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(DayFormScreen), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byType(DayFormScreen), findsNothing);
  });

  testWidgets('Back from an untouched form just leaves', (tester) async {
    await _openForm(tester);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(DayFormScreen), findsNothing);
    expect(find.text('Discard your changes?'), findsNothing);
  });
}
