import 'package:flutter/material.dart';
import 'package:productionflow/features/days/sheet_scene.dart';

/// The scenes shot on the day with who each needs, or a line saying there
/// are none.
class ScenesSection extends StatelessWidget {
  const ScenesSection({super.key, required this.scenes});

  final List<SheetScene> scenes;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Text('Scenes', style: Theme.of(context).textTheme.titleMedium),
      ),
      if (scenes.isEmpty)
        const ListTile(title: Text('No scenes are scheduled on this day.')),
      for (final scene in scenes)
        ListTile(
          leading: CircleAvatar(
            child: FittedBox(
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Text(scene.number),
              ),
            ),
          ),
          title: Text(
            scene.description.isEmpty
                ? 'Scene ${scene.number}'
                : scene.description,
          ),
          subtitle: Text(
            scene.participants.isEmpty
                ? 'Nobody assigned'
                : scene.participants.map((p) => p.displayName).join(', '),
          ),
        ),
    ],
  );
}
