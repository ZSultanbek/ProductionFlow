import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/features/auth/auth_model.dart';
import 'package:productionflow/features/settings/settings_model.dart';
import 'package:productionflow/features/settings/settings_screen.dart';
import 'package:provider/provider.dart';

import '../../fakes/fakes.dart';

void main() {
  testWidgets('the switch turns dark mode on; Sign out deletes the token', (
    tester,
  ) async {
    final secure = MemorySecureStore('kept');
    final auth = AuthModel(FakeAuthRepository(), secure, signedIn: true);
    final settings = SettingsModel(MemorySettingsStore());
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider.value(value: settings),
        ],
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );

    await tester.tap(find.byType(Switch));
    await tester.pump();
    expect(settings.dark, isTrue);

    await tester.tap(find.text('Sign out'));
    await tester.pump();
    expect(auth.signedIn, isFalse);
    expect(secure.token, isNull);
  });
}
