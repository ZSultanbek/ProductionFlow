import 'package:flutter/material.dart';
import 'package:productionflow/features/days/schedule_screen.dart';
import 'package:productionflow/features/places/places_screen.dart';
import 'package:productionflow/features/projects/projects_screen.dart';
import 'package:productionflow/features/settings/settings_screen.dart';

/// The signed-in side of the auth gate: one tab per feature.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    // IndexedStack keeps each tab's scroll position while you are on another.
    body: IndexedStack(
      index: _tab,
      children: const [
        ScheduleScreen(),
        PlacesScreen(),
        ProjectsScreen(),
        SettingsScreen(),
      ],
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: (i) => setState(() => _tab = i),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.event_note_outlined),
          label: 'Schedule',
        ),
        NavigationDestination(
          icon: Icon(Icons.place_outlined),
          label: 'Locations',
        ),
        NavigationDestination(
          icon: Icon(Icons.movie_outlined),
          label: 'Projects',
        ),
        NavigationDestination(
          icon: Icon(Icons.settings_outlined),
          label: 'Settings',
        ),
      ],
    ),
  );
}
