import 'package:flutter/material.dart';
import 'package:productionflow/core/widgets/empty_view.dart';
import 'package:productionflow/core/widgets/error_view.dart';
import 'package:productionflow/core/widgets/loading_view.dart';
import 'package:productionflow/features/projects/projects_model.dart';
import 'package:productionflow/features/projects/widgets/new_project_dialog.dart';
import 'package:provider/provider.dart';

/// The schedule before there is a project to show: the projects are still
/// loading, could not be loaded, or there are none yet (the first launch).
class NoProjectView extends StatelessWidget {
  const NoProjectView({super.key});

  @override
  Widget build(BuildContext context) {
    final projects = context.watch<ProjectsModel>();
    final error = projects.error;
    return Scaffold(
      appBar: AppBar(title: const Text('Schedule')),
      body: error != null
          ? ErrorView(error: error, onRetry: projects.load)
          : projects.loading
          ? const LoadingView()
          : EmptyView(
              message:
                  'A schedule belongs to a project, and you are not in '
                  'one yet.',
              actionLabel: 'Create your first project',
              onAction: () => createProject(context),
            ),
    );
  }
}
