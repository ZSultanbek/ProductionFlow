import 'package:flutter/material.dart';
import 'package:productionflow/features/days/day_validators.dart';
import 'package:productionflow/features/projects/projects_model.dart';
import 'package:provider/provider.dart';

/// Which project the new day belongs to. Only a producer may plan a day, so
/// only the projects I produce are offered.
class ProjectField extends StatelessWidget {
  const ProjectField({super.key, required this.value, required this.onChanged});

  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final mine = context.watch<ProjectsModel>().items.where((p) => p.canEdit);
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: const InputDecoration(labelText: 'Project'),
      validator: DayValidators.project,
      items: [
        for (final p in mine)
          DropdownMenuItem(value: p.id, child: Text(p.name)),
      ],
      onChanged: onChanged,
    );
  }
}
