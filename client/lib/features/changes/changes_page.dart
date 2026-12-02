import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'change_entry.dart';

/// The project's change feed (US-08): every applied day move and every scene
/// moved between days, newest first — the log nobody had to write by hand.
class ChangesPage extends ConsumerWidget {
  const ChangesPage({super.key, required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final changes = ref.watch(changesProvider(projectId));
    final days = ref.watch(daysProvider(projectId)).value ?? const <ShootingDay>[];
    final project = ref.watch(projectProvider(projectId)).value;

    return Scaffold(
      appBar: AppBar(title: const Text('Changes')),
      body: AsyncView<List<ChangeEvent>>(
        value: changes,
        onRetry: () => ref.invalidate(changesProvider(projectId)),
        builder: (events) => PageBody(
          onRefresh: () async {
            try {
              ref.invalidate(changesProvider(projectId));
              await ref.read(changesProvider(projectId).future);
            } on Object {
              // Shown by AsyncView.
            }
          },
          children: [
            if (project != null) Eyebrow(project.name),
            const SizedBox(height: AppTheme.space2),
            Text('History', style: Theme.of(context).textTheme.headlineLarge),
            const SizedBox(height: AppTheme.space2),
            Text(
              'Every confirmed change to a day, and every scene moved between days. '
              'Nothing here can be edited or deleted.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppTheme.space5),
            ChangeTimeline(
              events: events,
              dayName: dayNamer(days),
              empty: 'No changes yet. When a day moves, it shows up here.',
            ),
            const SizedBox(height: AppTheme.space7),
          ],
        ),
      ),
    );
  }
}
