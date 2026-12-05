import 'package:productionflow/core/api/json_field.dart';
import 'package:productionflow/features/days/person_ref.dart';

/// A scene as the call sheet lists it, with the people it needs.
class SheetScene {
  const SheetScene({
    required this.id,
    required this.number,
    required this.description,
    required this.participants,
  });

  factory SheetScene.fromJson(Map<String, dynamic> json) => SheetScene(
    id: readField<String>(json, 'id'),
    number: readField<String>(json, 'number'),
    description: readField<String>(json, 'description'),
    participants: [
      // Missing in a move preview, where a scene is only named: then empty.
      for (final p
          in readField<List<dynamic>?>(json, 'participants') ?? const [])
        PersonRef.fromJson(p as Map<String, dynamic>),
    ],
  );

  final String id;

  /// Text, not a number: `12A` and `7pt2` are real scene numbers.
  final String number;
  final String description;
  final List<PersonRef> participants;

  Map<String, dynamic> toJson() => {
    'id': id,
    'number': number,
    'description': description,
    'participants': [for (final p in participants) p.toJson()],
  };
}
