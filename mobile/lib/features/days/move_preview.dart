import 'package:productionflow/core/api/json_field.dart';
import 'package:productionflow/features/days/affected_person.dart';
import 'package:productionflow/features/days/sheet_scene.dart';

/// What moving a shooting day would do, before anything is written: the
/// scenes that move with it and everyone who has to know.
class MovePreview {
  const MovePreview({
    required this.token,
    required this.scenes,
    required this.people,
    required this.willNotifyCount,
  });

  factory MovePreview.fromJson(Map<String, dynamic> json) {
    final affected = readField<Map<String, dynamic>>(json, 'affected');
    return MovePreview(
      token: readField<String>(json, 'preview_token'),
      scenes: [
        for (final s in readField<List<dynamic>>(affected, 'scenes'))
          SheetScene.fromJson(s as Map<String, dynamic>),
      ],
      people: [
        for (final p in readField<List<dynamic>>(affected, 'participants'))
          AffectedPerson.fromJson(p as Map<String, dynamic>),
      ],
      willNotifyCount: readField<num>(json, 'will_notify_count').toInt(),
    );
  }

  /// Sent back with the apply: proves the change is the one that was shown.
  final String token;
  final List<SheetScene> scenes;
  final List<AffectedPerson> people;

  /// Affected people with an account, without the producer making the move.
  final int willNotifyCount;

  Map<String, dynamic> toJson() => {
    'preview_token': token,
    'affected': {
      'scenes': [for (final s in scenes) s.toJson()],
      'participants': [for (final p in people) p.toJson()],
    },
    'will_notify_count': willNotifyCount,
  };
}
