import 'package:flutter/material.dart';
import 'package:productionflow/core/widgets/busy_button.dart';
import 'package:productionflow/core/widgets/error_view.dart';
import 'package:productionflow/core/widgets/form_text_field.dart';
import 'package:productionflow/features/projects/project.dart';
import 'package:productionflow/features/projects/project_validators.dart';
import 'package:productionflow/features/projects/projects_model.dart';
import 'package:productionflow/features/settings/settings_model.dart';
import 'package:provider/provider.dart';

/// Asks for a name, creates the project and makes it the one the app works
/// in. Used by the Projects tab and by the first-launch empty schedule.
Future<void> createProject(BuildContext context) async {
  final settings = context.read<SettingsModel>();
  final created = await showDialog<Project>(
    context: context,
    builder: (_) => const NewProjectDialog(),
  );
  if (created == null) return; // cancelled
  await settings.setProject(created.id);
}

/// Asks for a name and creates the project. Pops with the created [Project];
/// Cancel pops with null.
class NewProjectDialog extends StatefulWidget {
  const NewProjectDialog({super.key});

  @override
  State<NewProjectDialog> createState() => _NewProjectDialogState();
}

class _NewProjectDialogState extends State<NewProjectDialog> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final form = _form.currentState;
    if (form == null || !form.validate()) return;
    final created = await context.read<ProjectsModel>().create(
      _name.text.trim(),
    );
    if (created == null) return; // the model keeps the reason; we stay open
    if (!mounted) return;
    Navigator.pop<Project>(context, created);
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<ProjectsModel>();
    final error = model.saveError;
    return AlertDialog(
      title: const Text('New project'),
      content: Form(
        key: _form,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FormTextField(
              controller: _name,
              label: 'Project name',
              action: TextInputAction.done,
              validator: ProjectValidators.name,
              onSubmitted: (_) => _create(),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  ErrorView.messageFor(error),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: model.saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        BusyButton(busy: model.saving, label: 'Create', onPressed: _create),
      ],
    );
  }
}
