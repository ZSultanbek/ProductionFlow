import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:productionflow/core/api/api_client.dart';
import 'package:productionflow/core/app/app.dart';
import 'package:productionflow/core/env.dart';
import 'package:productionflow/core/storage/flutter_secure_store.dart';
import 'package:productionflow/core/storage/prefs_settings_store.dart';
import 'package:productionflow/features/auth/auth_model.dart';
import 'package:productionflow/features/auth/auth_repository.dart';
import 'package:productionflow/features/auth/fake_auth_repository.dart';
import 'package:productionflow/features/auth/http_auth_repository.dart';
import 'package:productionflow/features/days/day_repository.dart';
import 'package:productionflow/features/days/fake_day_repository.dart';
import 'package:productionflow/features/days/http_day_repository.dart';
import 'package:productionflow/features/days/schedule_model.dart';
import 'package:productionflow/features/places/fake_place_repository.dart';
import 'package:productionflow/features/places/http_place_repository.dart';
import 'package:productionflow/features/places/place_cache.dart';
import 'package:productionflow/features/places/place_repository.dart';
import 'package:productionflow/features/places/places_model.dart';
import 'package:productionflow/features/projects/fake_project_repository.dart';
import 'package:productionflow/features/projects/http_project_repository.dart';
import 'package:productionflow/features/projects/project_repository.dart';
import 'package:productionflow/features/projects/projects_model.dart';
import 'package:productionflow/features/settings/settings_model.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// R19: the composition root. The only file that names an Http… class.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const store = FlutterSecureStore();
  final settings = SettingsModel(PrefsSettingsStore(SharedPreferencesAsync()));
  await settings.load(); // R20: before runApp, no flash of the wrong theme
  final signedIn = await store.readToken() != null;

  late final AuthModel authModel;
  final client = http.Client();
  final api = ApiClient(
    client,
    host: Env.apiHost,
    store: store,
    // Plain http is for a local server, and never leaves a debug build.
    cleartext: kDebugMode && Env.apiCleartext,
    // F3: a rejected token signs out; the auth gate then shows the login.
    onUnauthorized: () => authModel.signOut(),
  );

  final AuthRepository auth = Env.useFakes
      ? FakeAuthRepository()
      : HttpAuthRepository(api);
  final ProjectRepository projects = Env.useFakes
      ? FakeProjectRepository()
      : HttpProjectRepository(api);
  final DayRepository days = Env.useFakes
      ? FakeDayRepository()
      : HttpDayRepository(api);
  // The public catalogue: another host, and no token is ever sent to it.
  final PlaceRepository places = Env.useFakes
      ? FakePlaceRepository()
      : HttpPlaceRepository(
          ApiClient(client, host: Env.placesHost),
          PlaceCache(getApplicationDocumentsDirectory),
        );
  authModel = AuthModel(auth, store, signedIn: signedIn);
  final projectsModel = ProjectsModel(projects);
  final scheduleModel = ScheduleModel(days);

  // The schedule follows the chosen project: the remembered one when it is
  // still mine, otherwise the newest. Both models can change that answer.
  void showChosenProject() =>
      scheduleModel.show(projectsModel.pick(settings.projectId));
  projectsModel.addListener(showChosenProject);
  settings.addListener(showChosenProject);

  if (signedIn) {
    // Also checks that the stored token is still good.
    unawaited(authModel.loadUser());
    // After a sign-in the auth gate in App starts this load instead.
    unawaited(projectsModel.load());
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: authModel),
        ChangeNotifierProvider.value(value: projectsModel),
        ChangeNotifierProvider.value(value: scheduleModel),
        ChangeNotifierProvider(
          create: (_) => PlacesModel(places)..search(PlacesModel.startQuery),
        ),
        // The call sheet screen builds its own model from this.
        Provider<DayRepository>.value(value: days),
      ],
      child: const App(),
    ),
  );
}
