import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/features/settings/settings_model.dart';
import 'package:productionflow/features/settings/widgets/profile_tile.dart';
import 'package:provider/provider.dart';

import '../../fakes/fakes.dart';

// permission_handler talks to Android over this channel. The answer to
// requestPermissions is {permission: status}; the camera is permission 1.
const _channel = MethodChannel('flutter.baseflow.com/permissions/methods');
const _camera = 1;
const _denied = 0;
const _restricted = 2;
const _permanentlyDenied = 4;

void main() {
  final calls = <String>[];

  /// Android answers the camera request with [status].
  void answer(WidgetTester tester, int status) {
    calls.clear();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (
      call,
    ) async {
      calls.add(call.method);
      return call.method == 'requestPermissions' ? {_camera: status} : true;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        _channel,
        null,
      ),
    );
  }

  Future<SettingsModel> pumpTile(WidgetTester tester) async {
    final settings = SettingsModel(MemorySettingsStore());
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: settings,
        child: const MaterialApp(
          home: Scaffold(body: ProfileTile(user: null, photoPath: null)),
        ),
      ),
    );
    return settings;
  }

  testWidgets('denied: says why the camera is needed, keeps no photo', (
    tester,
  ) async {
    answer(tester, _denied);
    final settings = await pumpTile(tester);

    await tester.tap(find.byTooltip('Take a profile photo'));
    await tester.pump();

    expect(find.text('The camera is needed for a photo'), findsOneWidget);
    expect(settings.photoPath, isNull);
  });

  testWidgets('restricted: says the device blocks the camera', (tester) async {
    answer(tester, _restricted);
    await pumpTile(tester);

    await tester.tap(find.byTooltip('Take a profile photo'));
    await tester.pump();

    expect(find.text('The camera is blocked on this device'), findsOneWidget);
  });

  testWidgets('permanently denied: offers the system settings, and opens '
      'them only when asked to', (tester) async {
    answer(tester, _permanentlyDenied);
    await pumpTile(tester);

    await tester.tap(find.byTooltip('Take a profile photo'));
    await tester.pumpAndSettle();
    expect(find.text('The camera is off'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(calls, ['requestPermissions']);

    await tester.tap(find.byTooltip('Take a profile photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open Settings'));
    await tester.pumpAndSettle();
    expect(calls, [
      'requestPermissions',
      'requestPermissions',
      'openAppSettings',
    ]);
  });
}
