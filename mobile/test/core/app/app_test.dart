import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/core/app/app.dart';
import 'package:productionflow/core/app/home_screen.dart';
import 'package:productionflow/features/auth/login_screen.dart';

import '../../fakes/test_models.dart';

Future<TestModels> _pump(WidgetTester tester, {required String? token}) async {
  final models = TestModels(token: token);
  await tester.pumpWidget(models.wrap(const App()));
  return models;
}

void main() {
  group('the auth gate (F3)', () {
    testWidgets('no token: the app opens on the login screen', (tester) async {
      await _pump(tester, token: null);

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);
    });

    testWidgets('a stored token: the app opens signed in', (tester) async {
      await _pump(tester, token: 'kept');

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
    });

    testWidgets('signing in opens the app on that account\'s schedule and '
        'leaves no login behind', (tester) async {
      final models = await _pump(tester, token: null);

      unawaited(models.auth.login('madina@example.kz', 'correct horse'));
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Dead Air'), findsWidgets);
      expect(find.text('Tue, 8 Dec 2026'), findsOneWidget);
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      expect(navigator.canPop(), isFalse);
    });

    testWidgets('a 401 (or Sign out) returns to login, forgets the account, '
        'and Back cannot undo it', (tester) async {
      final models = await pumpSignedIn(tester);
      expect(models.schedule.items, isNotEmpty);

      // What ApiClient.onUnauthorized calls when the server rejects the token.
      unawaited(models.auth.signOut());
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(models.secure.token, isNull);
      expect(models.projects.items, isEmpty);
      expect(models.schedule.items, isEmpty);
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      expect(navigator.canPop(), isFalse);
    });
  });
}
