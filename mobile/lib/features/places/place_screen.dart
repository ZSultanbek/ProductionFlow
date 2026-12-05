import 'package:flutter/material.dart';
import 'package:productionflow/core/app/routes.dart';
import 'package:productionflow/core/dates.dart';
import 'package:productionflow/features/days/schedule_model.dart';
import 'package:productionflow/features/days/shooting_day.dart';
import 'package:productionflow/features/days/widgets/day_tile.dart';
import 'package:productionflow/features/places/place.dart';
import 'package:productionflow/features/places/place_usage.dart';
import 'package:productionflow/features/projects/projects_model.dart';
import 'package:productionflow/features/settings/settings_model.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

/// One place from the catalogue: look at it on the map, plan a shooting day
/// there, and see the days already planned there.
class PlaceScreen extends StatelessWidget {
  const PlaceScreen({super.key, required this.place});

  final Place place;

  // R34: launchUrl answers false when nothing can open the link; say so.
  Future<void> _openMap(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final opened = await launchUrl(place.mapUri);
    if (opened) return;
    messenger.showSnackBar(
      const SnackBar(content: Text('Could not open the map')),
    );
  }

  Future<void> _planDay(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final settings = context.read<SettingsModel>();
    // The form opens with this place as the location and returns the day.
    final saved = await Navigator.pushNamed<ShootingDay>(
      context,
      Routes.dayForm,
      arguments: place.label,
    );
    if (saved == null) return; // left without saving
    await settings.setProject(saved.projectId);
    messenger.showSnackBar(
      SnackBar(content: Text('Planned for ${Dates.long(saved.shootDate)}')),
    );
  }

  // F5: both resources on one screen: this place, and the days of the
  // chosen project that are planned at it.
  List<Widget> _planned(BuildContext context) {
    final schedule = context.watch<ScheduleModel>();
    final project = schedule.project;
    if (project == null) return const []; // not in a project: nothing to join
    final usage = PlaceUsage(place, schedule.items);
    return [
      Text(
        'Planned here in ${project.name}',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      if (usage.days.isEmpty)
        const ListTile(title: Text('No shooting days planned here yet.')),
      for (final day in usage.days)
        DayTile(
          day: day,
          deleting: false,
          onTap: () =>
              Navigator.pushNamed(context, Routes.day, arguments: day.id),
          onDelete: null, // days are deleted from the schedule, not here
        ),
      const SizedBox(height: 16),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // Only a producer plans days; with no such project there is no button.
    final canPlan = context.select<ProjectsModel, bool>(
      (m) => m.items.any((p) => p.canEdit),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Location')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(place.title, style: text.headlineSmall),
          Text(place.kindLabel, style: text.labelLarge),
          const SizedBox(height: 12),
          if (place.address.isNotEmpty) Text(place.address),
          Text('${place.point.lat}, ${place.point.lon}', style: text.bodySmall),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => _openMap(context),
            icon: const Icon(Icons.map_outlined),
            label: const Text('Open in OpenStreetMap'),
          ),
          if (canPlan)
            FilledButton.icon(
              onPressed: () => _planDay(context),
              icon: const Icon(Icons.event),
              label: const Text('Plan a shooting day here'),
            ),
          const SizedBox(height: 24),
          ..._planned(context),
          Text('© OpenStreetMap contributors', style: text.bodySmall),
        ],
      ),
    );
  }
}
