import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/features/days/day_form_screen.dart';
import 'package:productionflow/features/days/day_screen.dart';
import 'package:productionflow/features/days/move_preview_screen.dart';

import '../../fakes/test_models.dart';

/// Schedule → the call sheet of 8 Dec → Move → the form, filled in.
Future<TestModels> _openMoveForm(WidgetTester tester) async {
  final models = await pumpSignedIn(tester);
  await tester.tap(find.text('Tue, 8 Dec 2026'));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Move this day'));
  await tester.pumpAndSettle();
  return models;
}

/// 07:30 → 08:30 through the time picker.
Future<void> _pickAnHourLater(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(TextFormField, 'Call time'));
  await tester.pumpAndSettle();
  // The picker opens on the day's own 07:30; its keyboard mode takes numbers.
  await tester.tap(find.byIcon(Icons.keyboard_outlined));
  await tester.pumpAndSettle();
  // The hour field of the dialog, not a field of the form under it.
  final hour = find.descendant(
    of: find.byType(TimePickerDialog),
    matching: find.byType(TextField),
  );
  await tester.enterText(hour.first, '8');
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the form opens with the day as it is', (tester) async {
    await _openMoveForm(tester);

    expect(find.byType(DayFormScreen), findsOneWidget);
    expect(find.text('Tue, 8 Dec 2026'), findsWidgets);
    expect(find.text('07:30'), findsOneWidget);
    expect(find.text('Kok-Tobe Park, Almaty, upper lot'), findsOneWidget);
    expect(find.text('Project'), findsNothing); // a day stays in its project
  });

  testWidgets('moving to where the day already is says so and asks nothing', (
    tester,
  ) async {
    await _openMoveForm(tester);

    await tester.tap(find.text('See who it affects'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Nothing would change'), findsOneWidget);
    expect(find.byType(MovePreviewScreen), findsNothing);
  });

  testWidgets('a move shows who it affects first, and only the '
      'confirmation changes the day', (tester) async {
    final models = await _openMoveForm(tester);
    await _pickAnHourLater(tester);

    await tester.tap(find.text('See who it affects'));
    await tester.pumpAndSettle();

    expect(find.byType(MovePreviewScreen), findsOneWidget);
    expect(find.text('Call time: 07:30 → 08:30'), findsOneWidget);
    expect(find.text('Aisha (cast)'), findsOneWidget);
    expect(find.text('scenes 12A, 13'), findsOneWidget);
    expect(find.text('2 people will be notified.'), findsOneWidget);
    expect(models.schedule.items.first.callTime, '07:30'); // nothing yet

    await tester.tap(find.text('Move the day'));
    await tester.pumpAndSettle();

    // Back on the call sheet, which shows the day where it is now.
    expect(find.byType(DayScreen), findsOneWidget);
    expect(find.byType(DayFormScreen), findsNothing);
    expect(find.text('Call time 08:30'), findsOneWidget);
    expect(models.schedule.items.first.callTime, '08:30');
  });

  testWidgets('a preview that went stale is shown again, with a notice', (
    tester,
  ) async {
    final models = await _openMoveForm(tester);
    await _pickAnHourLater(tester);
    await tester.tap(find.text('See who it affects'));
    await tester.pumpAndSettle();
    models.dayRepo.stalePreviews = true; // changed on another phone

    await tester.tap(find.text('Move the day'));
    await tester.pumpAndSettle();

    expect(find.byType(MovePreviewScreen), findsOneWidget);
    expect(find.textContaining('The day changed after'), findsOneWidget);
    expect(models.schedule.items.first.callTime, '07:30');
  });

  testWidgets('crew sees the call sheet without the Move action', (
    tester,
  ) async {
    final models = await pumpSignedIn(tester);
    await models.settings.setProject('p-night-bus');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sun, 20 Dec 2026'));
    await tester.pumpAndSettle();

    expect(find.byType(DayScreen), findsOneWidget);
    expect(find.byTooltip('Move this day'), findsNothing);
  });
}
