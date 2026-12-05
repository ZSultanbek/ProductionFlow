import 'package:flutter/widgets.dart';
import 'package:productionflow/core/app/app.dart';
import 'package:productionflow/features/auth/auth_model.dart';
import 'package:productionflow/features/days/day_repository.dart';
import 'package:productionflow/features/days/schedule_model.dart';
import 'package:productionflow/features/places/places_model.dart';
import 'package:productionflow/features/projects/projects_model.dart';
import 'package:productionflow/features/settings/settings_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fakes.dart';

/// Every model the app provides, over fakes and wired as main.dart wires
/// them. A widget test pumps [wrap] and keeps this to look inside.
class TestModels {
  TestModels({
    String? token,
    FakeProjectRepository? projectRepo,
    FakeDayRepository? dayRepo,
    FakePlaceRepository? placeRepo,
  }) : secure = MemorySecureStore(token),
       placeRepo = placeRepo ?? FakePlaceRepository(),
       dayRepo = dayRepo ?? FakeDayRepository(),
       projectRepo = projectRepo ?? FakeProjectRepository() {
    auth = AuthModel(FakeAuthRepository(), secure, signedIn: token != null);
    projects = ProjectsModel(this.projectRepo);
    schedule = ScheduleModel(this.dayRepo);
    void showChosenProject() =>
        schedule.show(projects.pick(settings.projectId));
    projects.addListener(showChosenProject);
    settings.addListener(showChosenProject);
  }

  final MemorySecureStore secure;
  final FakeProjectRepository projectRepo;
  final FakeDayRepository dayRepo;
  final FakePlaceRepository placeRepo;
  final settings = SettingsModel(MemorySettingsStore());
  late final AuthModel auth;
  late final ProjectsModel projects;
  late final ScheduleModel schedule;

  Widget wrap(Widget child) => MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: settings),
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProvider.value(value: projects),
      ChangeNotifierProvider.value(value: schedule),
      ChangeNotifierProvider(
        create: (_) => PlacesModel(placeRepo)..search(PlacesModel.startQuery),
      ),
      Provider<DayRepository>.value(value: dayRepo),
    ],
    child: child,
  );
}

/// The whole app with a stored token, after its first loads: the Schedule
/// tab of the chosen project is on screen.
Future<TestModels> pumpSignedIn(
  WidgetTester tester, {
  FakeProjectRepository? projectRepo,
  FakeDayRepository? dayRepo,
  FakePlaceRepository? placeRepo,
}) async {
  final models = TestModels(
    token: 'kept',
    projectRepo: projectRepo,
    dayRepo: dayRepo,
    placeRepo: placeRepo,
  );
  await tester.pumpWidget(models.wrap(const App()));
  await models.projects.load(); // main.dart starts this when a token is stored
  await tester.pump();
  await tester.pump();
  return models;
}
