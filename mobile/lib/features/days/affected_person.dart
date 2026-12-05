import 'package:productionflow/core/api/json_field.dart';

/// Someone a move would affect, and why: the API's impact view, per person.
class AffectedPerson {
  const AffectedPerson({
    required this.id,
    required this.displayName,
    required this.role,
    required this.hasAccount,
    required this.onDay,
    required this.sceneNumbers,
  });

  factory AffectedPerson.fromJson(Map<String, dynamic> json) {
    final via = readField<Map<String, dynamic>>(json, 'via');
    return AffectedPerson(
      id: readField<String>(json, 'id'),
      displayName: readField<String>(json, 'display_name'),
      role: readField<String>(json, 'role'),
      hasAccount: readField<bool>(json, 'has_account'),
      onDay: readField<bool>(via, 'day'),
      sceneNumbers: [
        for (final n in readField<List<dynamic>>(via, 'scene_numbers'))
          n as String,
      ],
    );
  }

  final String id;
  final String displayName;
  final String role;

  /// false: added by name, never registered. Affected, but cannot be notified.
  final bool hasAccount;

  /// On set for the whole day.
  final bool onDay;

  /// The scenes of this day they are in.
  final List<String> sceneNumbers;

  /// R16: why this person is on the list, in words. Each person appears
  /// once, with every reason.
  String get reason => [
    if (onDay) 'on set all day',
    if (sceneNumbers.length == 1) 'scene ${sceneNumbers.single}',
    if (sceneNumbers.length > 1) 'scenes ${sceneNumbers.join(', ')}',
    if (!hasAccount) 'no account, tell them yourself',
  ].join(' · ');

  Map<String, dynamic> toJson() => {
    'id': id,
    'display_name': displayName,
    'role': role,
    'has_account': hasAccount,
    'via': {'day': onDay, 'scene_numbers': sceneNumbers},
  };
}
