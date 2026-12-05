import 'package:flutter/material.dart';
import 'package:productionflow/core/app/routes.dart';
import 'package:productionflow/core/dates.dart';
import 'package:productionflow/core/widgets/confirm_dialog.dart';
import 'package:productionflow/core/widgets/empty_view.dart';
import 'package:productionflow/core/widgets/error_view.dart';
import 'package:productionflow/core/widgets/loading_view.dart';
import 'package:productionflow/features/days/day_error_message.dart';
import 'package:productionflow/features/days/schedule_model.dart';
import 'package:productionflow/features/days/shooting_day.dart';
import 'package:productionflow/features/days/widgets/day_tile.dart';
import 'package:productionflow/features/days/widgets/no_project_view.dart';
import 'package:productionflow/features/settings/settings_model.dart';
import 'package:provider/provider.dart';

/// The shooting days of the chosen project.
class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});

  Future<void> _add(BuildContext context) async {
    final settings = context.read<SettingsModel>();
    final saved = await Navigator.pushNamed<ShootingDay>(
      context,
      Routes.dayForm,
    );
    if (saved == null) return; // left without saving
    // The form lets you pick another project: follow the day there.
    await settings.setProject(saved.projectId);
  }

  // F7: deleting asks first.
  Future<void> _delete(BuildContext context, ShootingDay day) async {
    final model = context.read<ScheduleModel>();
    final messenger = ScaffoldMessenger.of(context);
    final sure = await confirm(
      context,
      title: 'Delete this day?',
      message: '${Dates.long(day.shootDate)} will leave the schedule.',
      action: 'Delete',
    );
    if (!sure) return;
    await model.delete(day.id);
    final error = model.deleteError;
    if (error == null) return;
    messenger.showSnackBar(SnackBar(content: Text(dayErrorMessage(error))));
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<ScheduleModel>();
    final project = model.project;
    if (project == null) return const NoProjectView();
    final error = model.error;
    return Scaffold(
      appBar: AppBar(title: Text(project.name)),
      floatingActionButton: project.canEdit
          ? FloatingActionButton.extended(
              // Every tab stays mounted (IndexedStack), so two FABs would share the
              // default Hero tag and throw on the next push.
              heroTag: null,
              onPressed: () => _add(context),
              icon: const Icon(Icons.add),
              label: const Text('Add day'),
            )
          : null,
      // R21: loading, error with Retry, empty with an action, data.
      body: error != null
          ? ErrorView(error: error, onRetry: model.load)
          : model.loading && model.items.isEmpty
          ? const LoadingView()
          : model.items.isEmpty
          ? EmptyView(
              message: 'No shooting days yet.',
              actionLabel: project.canEdit ? 'Plan the first day' : 'Refresh',
              onAction: project.canEdit ? () => _add(context) : model.load,
            )
          : RefreshIndicator(
              onRefresh: model.load,
              child: ListView(
                children: [
                  for (final day in model.items)
                    DayTile(
                      day: day,
                      deleting: model.deleting.contains(day.id),
                      onTap: () => Navigator.pushNamed(
                        context,
                        Routes.day,
                        arguments: day.id,
                      ),
                      onDelete: project.canEdit
                          ? () => _delete(context, day)
                          : null,
                    ),
                ],
              ),
            ),
    );
  }
}
