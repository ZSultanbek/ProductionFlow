import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/dates.dart';
import '../../core/models.dart';
import '../../core/places.dart';
import '../../core/providers.dart';
import '../../core/routes.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../shooting_day/add_day_dialog.dart';
import 'place_widgets.dart';

/// One place: where it is, the days already planned there in my projects,
/// and — for a producer — a day planned there in two taps.
class PlacePage extends ConsumerWidget {
  const PlacePage({super.key, required this.place});

  final Place place;

  Future<void> _openMap(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final opened = await launchUrl(place.mapUri, mode: LaunchMode.externalApplication);
    if (!opened) {
      messenger.showSnackBar(const SnackBar(content: Text('Could not open the map')));
    }
  }

  /// Which project, then the usual Add day form with this place filled in.
  Future<void> _planDay(BuildContext context, WidgetRef ref, List<Project> mine) async {
    final project = mine.length == 1
        ? mine.single
        : await showDialog<Project>(
            context: context,
            builder: (context) => SimpleDialog(
              title: const Text('Plan it in which project?'),
              children: [
                for (final p in mine)
                  SimpleDialogOption(
                    onPressed: () => Navigator.of(context).pop(p),
                    child: Text(p.name),
                  ),
              ],
            ),
          );
    if (project == null || !context.mounted) {
      return;
    }
    final day = await showDialog<ShootingDay>(
      context: context,
      builder: (context) => AddDayDialog(projectId: project.id, initialLocation: place.label),
    );
    if (day == null || !context.mounted) {
      return;
    }
    ref.invalidate(daysProvider(project.id));
    ref.invalidate(todayProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Planned for ${formatShootDate(day.shootDate)} in ${project.name}'),
        action: SnackBarAction(
          label: 'Open',
          onPressed: () => GoRouter.of(context).go(Routes.day(project.id, day.id)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final producing = [
      for (final p in ref.watch(projectsProvider).value ?? const <Project>[])
        if (p.iAmProducer) p,
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Place')),
      body: PageBody(
        children: [
          PlaceMap(point: place.point),
          const SizedBox(height: AppTheme.space5),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PlaceBadge(kind: place.kind, size: 52),
              const SizedBox(width: AppTheme.space4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Eyebrow(place.kindLabel),
                    const SizedBox(height: AppTheme.space1),
                    Text(place.title, style: theme.textTheme.headlineMedium),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.space4),
          if (place.address.isNotEmpty)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.place_outlined, size: 20, color: theme.colorScheme.onSurfaceVariant),
                const SizedBox(width: AppTheme.space2),
                Expanded(child: Text(place.address, style: theme.textTheme.bodyLarge)),
              ],
            ),
          const SizedBox(height: AppTheme.space1),
          Text(
            '${place.point.lat.toStringAsFixed(5)}, ${place.point.lon.toStringAsFixed(5)}',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: AppTheme.space5),
          Wrap(
            spacing: AppTheme.space3,
            runSpacing: AppTheme.space3,
            children: [
              if (producing.isNotEmpty)
                FilledButton.icon(
                  onPressed: () => _planDay(context, ref, producing),
                  icon: const Icon(Icons.event_available_rounded, size: 18),
                  label: const Text('Plan a shooting day here'),
                ),
              OutlinedButton.icon(
                onPressed: () => _openMap(context),
                icon: const Icon(Icons.map_outlined, size: 18),
                label: const Text('Open in OpenStreetMap'),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.space7),
          _PlannedHere(place: place),
          const SizedBox(height: AppTheme.space6),
          const OsmAttribution(),
          const SizedBox(height: AppTheme.space7),
        ],
      ),
    );
  }
}

/// The days in my projects whose location starts with this place's label.
/// A day's location is free text, so this is a match on words, not an id:
/// "Plan a shooting day here" writes the label, and a producer can add to it
/// ("Kok-Tobe, Almaty — upper lot") without losing the link.
class _PlannedHere extends ConsumerWidget {
  const _PlannedHere({required this.place});

  final Place place;

  static bool isAt(ShootingDay day, Place place) =>
      day.location.toLowerCase().startsWith(place.label.toLowerCase()) ||
      day.location.toLowerCase().startsWith(place.title.toLowerCase());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final projects = ref.watch(projectsProvider).value ?? const <Project>[];
    final here = <(Project, ShootingDay)>[
      for (final project in projects)
        for (final day in ref.watch(daysProvider(project.id)).value ?? const <ShootingDay>[])
          if (isAt(day, place)) (project, day),
    ]..sort((a, b) => '${a.$2.shootDate} ${a.$2.callTime}'.compareTo('${b.$2.shootDate} ${b.$2.callTime}'));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader('Planned here', count: here.isEmpty ? null : here.length),
        if (here.isEmpty)
          Text(
            'No shooting days at this place in your projects yet.',
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        for (final (project, day) in here)
          Card(
            margin: const EdgeInsets.only(bottom: AppTheme.space2),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: const Icon(Icons.event_rounded),
              title: Text('${formatShootDate(day.shootDate)} · call ${day.callTime}'),
              subtitle: Text(project.name),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.go(Routes.day(project.id, day.id)),
            ),
          ),
      ],
    );
  }
}
