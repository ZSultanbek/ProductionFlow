import 'package:flutter/material.dart';
import 'package:productionflow/core/app/routes.dart';
import 'package:productionflow/features/auth/auth_model.dart';
import 'package:productionflow/features/auth/user.dart';
import 'package:productionflow/features/settings/settings_model.dart';
import 'package:productionflow/features/settings/widgets/profile_tile.dart';
import 'package:provider/provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsModel>();
    // select: this tile rebuilds when the account changes, not while a
    // sign-in is busy.
    final user = context.select<AuthModel, User?>((m) => m.user);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          ProfileTile(user: user, photoPath: settings.photoPath),
          SwitchListTile(
            title: const Text('Dark mode'),
            value: settings.dark,
            onChanged: context.read<SettingsModel>().setDark,
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About'),
            onTap: () => Navigator.pushNamed(context, Routes.about),
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Sign out'),
            // The auth gate in App does the navigating.
            onTap: context.read<AuthModel>().signOut,
          ),
        ],
      ),
    );
  }
}
