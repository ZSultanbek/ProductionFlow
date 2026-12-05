import 'package:flutter/material.dart';
import 'package:productionflow/features/settings/settings_screen.dart';

/// The signed-in side of the auth gate. The tabs arrive with their features;
/// until then Settings is all there is.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => const SettingsScreen();
}
