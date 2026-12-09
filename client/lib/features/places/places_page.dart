import 'package:flutter/material.dart';

import '../../core/places.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../app_shell/app_shell.dart';
import 'place_page.dart';
import 'place_search_view.dart';

/// The Places tab: look for somewhere to shoot, anywhere on OpenStreetMap.
/// Ported from mobile/'s Locations tab, in this app's look.
class PlacesPage extends StatelessWidget {
  const PlacesPage({super.key});

  void _open(BuildContext context, Place place) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (context) => PlacePage(place: place)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Places'),
        actions: const [AccountButton(), SizedBox(width: AppTheme.space2)],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: PageBody.maxWidth),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppTheme.space5, AppTheme.space5, AppTheme.space5, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Eyebrow('Locations'),
                const SizedBox(height: AppTheme.space2),
                Text('Find somewhere to shoot', style: theme.textTheme.headlineLarge),
                const SizedBox(height: AppTheme.space2),
                Text(
                  'Open a place to see it on the map, the days already planned there, '
                  'and — if you produce a project — to plan one.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: AppTheme.space5),
                Expanded(child: PlaceSearchView(onPick: (place) => _open(context, place))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
