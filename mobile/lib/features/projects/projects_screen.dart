import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:productionflow/core/widgets/empty_view.dart';
import 'package:productionflow/core/widgets/error_view.dart';
import 'package:productionflow/core/widgets/loading_view.dart';
import 'package:productionflow/features/projects/project.dart';
import 'package:productionflow/features/projects/projects_model.dart';
import 'package:productionflow/features/projects/widgets/new_project_dialog.dart';
import 'package:productionflow/features/projects/widgets/project_tile.dart';
import 'package:productionflow/features/settings/settings_model.dart';
import 'package:provider/provider.dart';

/// My projects. Tapping one makes it the project the app works in.
class ProjectsScreen extends StatelessWidget {
  const ProjectsScreen({super.key});

  Future<void> _newProject(BuildContext context) async {
    final settings = context.read<SettingsModel>();
    final created = await showDialog<Project>(
      context: context,
      builder: (_) => const NewProjectDialog(),
    );
    if (created == null) return; // cancelled
    // A new project is the one you want to work in next.
    await settings.setProject(created.id);
  }

  Future<void> _copyInvite(BuildContext context, String link) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: link));
    messenger.showSnackBar(const SnackBar(content: Text('Invite link copied')));
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<ProjectsModel>();
    final remembered = context.select<SettingsModel, String?>(
      (s) => s.projectId,
    );
    final currentId = model.pick(remembered)?.id;
    final error = model.error;
    return Scaffold(
      appBar: AppBar(title: const Text('Projects')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _newProject(context),
        icon: const Icon(Icons.add),
        label: const Text('New project'),
      ),
      // R21: loading, error with Retry, empty with an action, data.
      body: model.loading && model.items.isEmpty
          ? const LoadingView()
          : error != null
          ? ErrorView(error: error, onRetry: model.load)
          : model.items.isEmpty
          ? EmptyView(
              message: 'You are not in a project yet.',
              actionLabel: 'Create your first project',
              onAction: () => _newProject(context),
            )
          : RefreshIndicator(
              onRefresh: model.load,
              child: ListView(
                children: [
                  for (final project in model.items)
                    ProjectTile(
                      project: project,
                      current: project.id == currentId,
                      onTap: () => unawaited(
                        context.read<SettingsModel>().setProject(project.id),
                      ),
                      onCopyInvite: (link) => _copyInvite(context, link),
                    ),
                ],
              ),
            ),
    );
  }
}
