import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/core/app/app.dart';
import 'package:productionflow/core/app/home_screen.dart';
import 'package:productionflow/features/auth/auth_model.dart';
import 'package:productionflow/features/auth/login_screen.dart';
import 'package:productionflow/features/projects/projects_model.dart';
import 'package:productionflow/features/settings/settings_model.dart';
import 'package:provider/provider.dart';

import '../../fakes/fakes.dart';

Future<AuthModel> _pump(WidgetTester tester, {required String? token}) async {
  final store = MemorySecureStore(token);
  final auth = AuthModel(FakeAuthRepository(), store, signedIn: token != null);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => SettingsModel(MemorySettingsStore()),
        ),
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider(
          create: (_) => ProjectsModel(FakeProjectRepository()),
        ),
      ],
      child: const App(),
    ),
  );
  return auth;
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

    testWidgets('signing in opens the app and leaves no login behind', (
      tester,
    ) async {
      final auth = await _pump(tester, token: null);

      unawaited(auth.login('madina@example.kz', 'correct horse'));
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      expect(navigator.canPop(), isFalse);
    });

    testWidgets('a 401 (or Sign out) returns to login, and Back cannot undo '
        'it', (tester) async {
      final auth = await _pump(tester, token: 'expired');

      // What ApiClient.onUnauthorized calls when the server rejects the token.
      unawaited(auth.signOut());
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      expect(navigator.canPop(), isFalse);
    });
  });
}
