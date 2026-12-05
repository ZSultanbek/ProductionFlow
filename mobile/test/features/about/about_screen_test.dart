import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:productionflow/features/about/about_screen.dart';

void main() {
  testWidgets('About shows version, build, mode, environment and hosts', (
    tester,
  ) async {
    PackageInfo.setMockInitialValues(
      appName: 'ProductionFlow',
      packageName: 'kz.productionflow.mobile',
      version: '1.2.3',
      buildNumber: '7',
      buildSignature: '',
    );

    await tester.pumpWidget(const MaterialApp(home: AboutScreen()));
    await tester.pump();

    expect(find.text('1.2.3 (7)'), findsOneWidget);
    expect(find.text('debug'), findsOneWidget); // tests run in debug mode
    expect(find.text('local'), findsOneWidget); // the default ENV
    expect(find.text('photon.komoot.io'), findsOneWidget);
  });
}
