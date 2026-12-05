import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:productionflow/core/env.dart';

/// Which build is this: version, mode, environment and hosts (R41, F17).
class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  // A field, not a call in build(): build may run many times.
  final _info = PackageInfo.fromPlatform();

  static const _mode = kReleaseMode
      ? 'release'
      : kProfileMode
      ? 'profile'
      : 'debug';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('About')),
    body: FutureBuilder(
      future: _info,
      builder: (context, snapshot) {
        final info = snapshot.data;
        return ListView(
          children: [
            ListTile(
              title: const Text('Version'),
              subtitle: Text(
                info == null ? '…' : '${info.version} (${info.buildNumber})',
              ),
            ),
            const ListTile(title: Text('Build mode'), subtitle: Text(_mode)),
            const ListTile(
              title: Text('Environment'),
              subtitle: Text(Env.name),
            ),
            const ListTile(
              title: Text('Data'),
              subtitle: Text(Env.useFakes ? 'fakes (USE_FAKES)' : 'real API'),
            ),
            const ListTile(
              title: Text('API host'),
              subtitle: Text(Env.apiHost),
            ),
            const ListTile(
              title: Text('Places host'),
              subtitle: Text(Env.placesHost),
            ),
            ListTile(
              title: const Text('Licences'),
              onTap: () => showLicensePage(context: context),
            ),
          ],
        );
      },
    ),
  );
}
