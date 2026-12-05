import 'dart:async';

import 'package:flutter/material.dart';
import 'package:productionflow/core/app/home_screen.dart';
import 'package:productionflow/core/app/routes.dart';
import 'package:productionflow/features/about/about_screen.dart';
import 'package:productionflow/features/auth/auth_model.dart';
import 'package:productionflow/features/auth/login_screen.dart';
import 'package:productionflow/features/days/day_detail_model.dart';
import 'package:productionflow/features/days/day_draft.dart';
import 'package:productionflow/features/days/day_form_screen.dart';
import 'package:productionflow/features/days/day_repository.dart';
import 'package:productionflow/features/days/day_screen.dart';
import 'package:productionflow/features/days/move_model.dart';
import 'package:productionflow/features/days/move_preview_screen.dart';
import 'package:productionflow/features/days/shooting_day.dart';
import 'package:productionflow/features/places/place.dart';
import 'package:productionflow/features/places/place_screen.dart';
import 'package:productionflow/features/projects/projects_model.dart';
import 'package:productionflow/features/settings/settings_model.dart';
import 'package:provider/provider.dart';

/// The MaterialApp and the auth gate (F3): the one place that decides
/// between the login screen and the app.
class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  // The one literal colour; everything else comes from the scheme it seeds.
  static const _seed = Colors.brown;

  final _navigator = GlobalKey<NavigatorState>();
  late final AuthModel _auth;
  late bool _signedIn;

  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthModel>()..addListener(_onAuthChanged);
    _signedIn = _auth.signedIn;
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }

  // Signing in, signing out and a 401 all arrive here as one change of
  // signedIn. Every screen of the other side is removed, so Back can never
  // return to it.
  void _onAuthChanged() {
    if (_auth.signedIn == _signedIn) return;
    _signedIn = _auth.signedIn;
    // Whoever signs in gets their own projects; nothing of the last account
    // stays in memory for the next one.
    final projects = context.read<ProjectsModel>();
    _signedIn ? unawaited(projects.load()) : projects.clear();
    _navigator.currentState?.pushNamedAndRemoveUntil(
      _signedIn ? Routes.home : Routes.login,
      (_) => false,
    );
  }

  static Route<Object?> _route(RouteSettings s) => switch (s.name) {
    // Typed, so pushNamed<ShootingDay> gets the saved day back.
    Routes.dayForm => MaterialPageRoute<ShootingDay>(
      settings: s,
      builder: (_) => switch (s.arguments) {
        final ShootingDay day => DayFormScreen(day: day), // move this day
        final String location => DayFormScreen(location: location),
        _ => const DayFormScreen(),
      },
    ),
    Routes.dayMove => MaterialPageRoute<ShootingDay>(
      settings: s,
      builder: (context) {
        // Always pushed with the day and where it should go.
        final (day, to) = s.arguments as (ShootingDay, DayDraft);
        return ChangeNotifierProvider(
          create: (_) =>
              MoveModel(context.read<DayRepository>(), day, to)..load(),
          child: const MovePreviewScreen(),
        );
      },
    ),
    Routes.day => MaterialPageRoute<void>(
      settings: s,
      // The call sheet's model lives exactly as long as its screen.
      builder: (context) => ChangeNotifierProvider(
        create: (_) => DayDetailModel(
          context.read<DayRepository>(),
          s.arguments as String, // always pushed with the day's id
        )..load(),
        child: const DayScreen(),
      ),
    ),
    Routes.place => MaterialPageRoute<void>(
      settings: s,
      // Always pushed with the Place that was tapped.
      builder: (_) => PlaceScreen(place: s.arguments as Place),
    ),
    _ => MaterialPageRoute<void>(
      settings: s,
      builder: (_) => switch (s.name) {
        Routes.login => const LoginScreen(),
        Routes.about => const AboutScreen(),
        _ => const HomeScreen(),
      },
    ),
  };

  @override
  Widget build(BuildContext context) {
    // select: the whole app rebuilds only when the theme changes.
    final dark = context.select<SettingsModel, bool>((s) => s.dark);
    return MaterialApp(
      title: 'ProductionFlow',
      navigatorKey: _navigator,
      theme: ThemeData(colorSchemeSeed: _seed),
      darkTheme: ThemeData(colorSchemeSeed: _seed, brightness: Brightness.dark),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      // R28: the first screen depends on the stored token.
      initialRoute: _signedIn ? Routes.home : Routes.login,
      // Exactly one initial route: the login must not get home pushed under it.
      onGenerateInitialRoutes: (name) => [_route(RouteSettings(name: name))],
      onGenerateRoute: _route,
    );
  }
}
