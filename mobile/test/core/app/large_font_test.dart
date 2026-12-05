import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:productionflow/core/app/app.dart';
import 'package:productionflow/features/about/about_screen.dart';
import 'package:productionflow/features/days/day_form_screen.dart';
import 'package:productionflow/features/days/day_screen.dart';
import 'package:productionflow/features/days/move_preview_screen.dart';
import 'package:productionflow/features/places/place_screen.dart';

import '../../fakes/test_models.dart';

/// F6: the largest system font on a small phone. An overflowing Row or
/// Column throws while it is painted, and any exception fails the test, so
/// walking through the screens is the whole check.
void _smallPhoneLargestFont(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = 2; // Android's largest
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}

Future<void> _back(WidgetTester tester) async {
  await tester.pageBack();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the login screen fits, with the name field too', (tester) async {
    _smallPhoneLargestFont(tester);
    await tester.pumpWidget(TestModels(token: null).wrap(const App()));

    await tester.ensureVisible(find.text('Create an account'));
    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();

    expect(find.text('Your name'), findsOneWidget);
  });

  testWidgets('every signed-in screen fits', (tester) async {
    _smallPhoneLargestFont(tester);
    PackageInfo.setMockInitialValues(
      appName: 'ProductionFlow',
      packageName: 'kz.productionflow.mobile',
      version: '1.1.0',
      buildNumber: '2',
      buildSignature: '',
    );
    await pumpSignedIn(tester);

    // Schedule → call sheet → move form → who it affects.
    await tester.tap(find.text('Tue, 8 Dec 2026'));
    await tester.pumpAndSettle();
    expect(find.byType(DayScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Move this day'));
    await tester.pumpAndSettle();
    expect(find.byType(DayFormScreen), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Location (optional)'),
      'Panfilov Park, Almaty',
    );
    await tester.ensureVisible(find.text('See who it affects'));
    await tester.tap(find.text('See who it affects'));
    await tester.pumpAndSettle();
    expect(find.byType(MovePreviewScreen), findsOneWidget);
    await _back(tester); // the form: it has input, so it asks
    await _back(tester);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    await _back(tester);

    // Locations → a place.
    await tester.tap(find.byIcon(Icons.place_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kok-Tobe Park'));
    await tester.pumpAndSettle();
    expect(find.byType(PlaceScreen), findsOneWidget);
    await _back(tester);

    // Projects, Settings → About.
    await tester.tap(find.byIcon(Icons.movie_outlined).last);
    await tester.pumpAndSettle();
    expect(find.text('New project'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
    expect(find.byType(AboutScreen), findsOneWidget);
  });
}
