import 'package:flutter/material.dart';
import 'package:productionflow/features/auth/auth_model.dart';
import 'package:provider/provider.dart';

/// The signed-in side of the auth gate. The tabs arrive with their features.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // select: the greeting rebuilds when the name arrives, not on every
    // busy / error notification of AuthModel.
    final name = context.select<AuthModel, String?>((m) => m.user?.displayName);
    return Scaffold(
      appBar: AppBar(
        title: const Text('ProductionFlow'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: context.read<AuthModel>().signOut,
          ),
        ],
      ),
      body: Center(child: Text(name == null ? 'Signed in' : 'Hello, $name')),
    );
  }
}
