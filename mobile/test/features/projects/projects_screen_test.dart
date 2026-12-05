import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/features/projects/projects_model.dart';
import 'package:productionflow/features/projects/projects_screen.dart';
import 'package:productionflow/features/settings/settings_model.dart';
import 'package:provider/provider.dart';

import '../../fakes/fakes.dart';

Future<SettingsModel> _pump(
  WidgetTester tester,
  FakeProjectRepository repo,
) async {
  final settings = SettingsModel(MemorySettingsStore());
  final model = ProjectsModel(repo);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: model),
      ],
      child: const MaterialApp(home: ProjectsScreen()),
    ),
  );
  await model.load();
  await tester.pump();
  return settings;
}

void main() {
  testWidgets('data: the list, and a tap chooses the project', (tester) async {
    final settings = await _pump(tester, FakeProjectRepository());

    expect(find.text('Dead Air'), findsOneWidget);
    expect(find.text('You are crew'), findsOneWidget);

    await tester.tap(find.text('Night Bus'));
    await tester.pump();

    expect(settings.projectId, 'p-night-bus');
  });

  testWidgets('empty: says so and offers the way out', (tester) async {
    await _pump(tester, FakeProjectRepository(projects: []));

    expect(find.text('You are not in a project yet.'), findsOneWidget);
    expect(find.text('Create your first project'), findsOneWidget);
  });

  testWidgets('error: the status and Retry, which loads again', (tester) async {
    final repo = FakeProjectRepository(error: const ServerException(503));
    await _pump(tester, repo);

    expect(find.textContaining('503'), findsOneWidget);

    repo.error = null;
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Dead Air'), findsOneWidget);
  });

  testWidgets('New project: an empty name is refused beside the field; a '
      'real one is created and chosen', (tester) async {
    final settings = await _pump(tester, FakeProjectRepository());
    await tester.tap(find.text('New project'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create'));
    await tester.pump();
    expect(find.text('Give the project a name'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'Second Unit');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(find.text('Second Unit'), findsOneWidget);
    expect(settings.projectId, 'p-3');
  });
}
