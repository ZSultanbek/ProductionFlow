import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/features/auth/auth_model.dart';
import 'package:productionflow/features/auth/login_screen.dart';
import 'package:provider/provider.dart';

import '../../fakes/fakes.dart';

const _delay = Duration(milliseconds: 10);

Future<FakeAuthRepository> _pump(WidgetTester tester) async {
  final repo = FakeAuthRepository(delay: _delay);
  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => AuthModel(repo, MemorySecureStore(), signedIn: false),
      child: const MaterialApp(home: LoginScreen()),
    ),
  );
  return repo;
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  testWidgets('empty fields are refused beside the field, with no request', (
    tester,
  ) async {
    final repo = await _pump(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pump();

    expect(find.text('Enter your email'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
    expect(repo.logins, 0);
  });

  testWidgets('a wrong password says so', (tester) async {
    await _pump(tester);
    await tester.enterText(_field('Email'), 'madina@example.kz');
    await tester.enterText(_field('Password'), 'wrong');

    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pump(_delay);
    await tester.pump();

    expect(find.text('Wrong email or password'), findsOneWidget);
  });

  testWidgets('the button is disabled in flight: a double tap is one request '
      '(R26)', (tester) async {
    final repo = await _pump(tester);
    await tester.enterText(_field('Email'), 'madina@example.kz');
    await tester.enterText(_field('Password'), 'correct horse');

    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(FilledButton), warnIfMissed: false);
    await tester.pump(_delay);

    expect(repo.logins, 1);
  });

  testWidgets('switching to Create an account keeps each error under its '
      'own field', (tester) async {
    await _pump(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pump();

    await tester.tap(find.text('Create an account'));
    await tester.pump();

    Finder errorIn(String field, String message) =>
        find.descendant(of: _field(field), matching: find.text(message));
    // Without keys the errors slide one field up: the email's lands under
    // the new name field, the password's under the email.
    expect(errorIn('Email', 'Enter your email'), findsOneWidget);
    expect(errorIn('Password', 'Enter your password'), findsOneWidget);
    expect(errorIn('Your name', 'Enter your email'), findsNothing);
  });

  testWidgets('creating an account asks for a name and 8 characters', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.text('Create an account'));
    await tester.pump();
    await tester.enterText(_field('Email'), 'new@example.kz');
    await tester.enterText(_field('Password'), 'short');

    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pump();

    expect(find.text('Enter your name'), findsOneWidget);
    expect(find.text('At least 8 characters'), findsOneWidget);
  });
}
