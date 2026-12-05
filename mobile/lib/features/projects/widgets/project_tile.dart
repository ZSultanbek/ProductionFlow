import 'package:flutter/material.dart';
import 'package:productionflow/features/projects/project.dart';

/// One project in the list: the one being worked in carries the check mark,
/// and a producer gets a button that copies the invite link.
class ProjectTile extends StatelessWidget {
  const ProjectTile({
    super.key,
    required this.project,
    required this.current,
    required this.onTap,
    required this.onCopyInvite,
  });

  final Project project;
  final bool current;
  final VoidCallback onTap;

  /// Called with the link when the copy button is pressed.
  final ValueChanged<String> onCopyInvite;

  @override
  Widget build(BuildContext context) {
    final invite = project.inviteUrl;
    return ListTile(
      leading: Icon(
        current ? Icons.check_circle : Icons.movie_outlined,
        color: current ? Theme.of(context).colorScheme.primary : null,
      ),
      title: Text(project.name),
      subtitle: Text('You are ${project.myRole}'),
      selected: current,
      onTap: onTap,
      trailing: invite == null
          ? null
          : IconButton(
              tooltip: 'Copy the invite link',
              icon: const Icon(Icons.link),
              onPressed: () => onCopyInvite(invite),
            ),
    );
  }
}
