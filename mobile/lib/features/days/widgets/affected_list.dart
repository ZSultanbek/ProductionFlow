import 'package:flutter/material.dart';
import 'package:productionflow/features/days/move_preview.dart';

/// Who and what a move affects: the scenes that move with the day, then
/// each person once with every reason they are on the list.
class AffectedList extends StatelessWidget {
  const AffectedList({super.key, required this.preview});

  final MovePreview preview;

  @override
  Widget build(BuildContext context) {
    final title = Theme.of(context).textTheme.titleMedium;
    final notify = preview.willNotifyCount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Scenes that move with the day', style: title),
        if (preview.scenes.isEmpty)
          const ListTile(title: Text('No scenes are scheduled on this day.')),
        for (final scene in preview.scenes)
          ListTile(
            leading: const Icon(Icons.movie_outlined),
            title: Text('Scene ${scene.number}'),
            subtitle: scene.description.isEmpty
                ? null
                : Text(scene.description),
          ),
        const SizedBox(height: 8),
        Text('People this affects', style: title),
        if (preview.people.isEmpty)
          const ListTile(title: Text('Nobody is attached to this day yet.')),
        for (final person in preview.people)
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: Text('${person.displayName} (${person.role})'),
            subtitle: Text(person.reason),
          ),
        const SizedBox(height: 8),
        Text(
          notify == 0
              ? 'Nobody will be notified.'
              : notify == 1
              ? '1 person will be notified.'
              : '$notify people will be notified.',
        ),
      ],
    );
  }
}
