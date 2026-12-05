import 'package:productionflow/core/api/json_field.dart';
import 'package:productionflow/core/dates.dart';
import 'package:productionflow/features/days/person_ref.dart';
import 'package:productionflow/features/days/sheet_scene.dart';
import 'package:productionflow/features/days/shooting_day.dart';

/// One shooting day in full: when, where, which scenes and who is needed.
class CallSheet {
  const CallSheet({
    required this.id,
    required this.projectId,
    required this.projectName,
    required this.myRole,
    required this.shootDate,
    required this.callTime,
    required this.location,
    required this.updatedAt,
    required this.onSetAllDay,
    required this.scenes,
  });

  factory CallSheet.fromJson(Map<String, dynamic> json) {
    final project = readField<Map<String, dynamic>>(json, 'project');
    return CallSheet(
      id: readField<String>(json, 'id'),
      projectId: readField<String>(project, 'id'),
      projectName: readField<String>(project, 'name'),
      myRole: readField<String>(project, 'my_role'),
      shootDate: readDate(json, 'shoot_date'),
      callTime: readField<String>(json, 'call_time'),
      location: readField<String>(json, 'location'),
      updatedAt: readDate(json, 'updated_at'),
      // Nested objects are parsed by their own fromJson.
      onSetAllDay: [
        for (final p in readField<List<dynamic>>(json, 'on_set_all_day'))
          PersonRef.fromJson(p as Map<String, dynamic>),
      ],
      scenes: [
        for (final s in readField<List<dynamic>>(json, 'scenes'))
          SheetScene.fromJson(s as Map<String, dynamic>),
      ],
    );
  }

  final String id;
  final String projectId;
  final String projectName;
  final String myRole;
  final DateTime shootDate;
  final String callTime;
  final String location;
  final DateTime updatedAt;

  /// People on set for the whole day, not tied to a scene.
  final List<PersonRef> onSetAllDay;
  final List<SheetScene> scenes;

  bool get canEdit => myRole == 'producer';

  /// The same day as the schedule lists it: what the move form starts from.
  ShootingDay get day => ShootingDay(
    id: id,
    projectId: projectId,
    shootDate: shootDate,
    callTime: callTime,
    location: location,
    sceneCount: scenes.length,
    updatedAt: updatedAt,
  );

  /// R16: how many different people this day needs. Someone in two scenes,
  /// or in a scene and on set all day, is still one person.
  int get peopleCount => {
    for (final p in onSetAllDay) p.id,
    for (final s in scenes)
      for (final p in s.participants) p.id,
  }.length;

  Map<String, dynamic> toJson() => {
    'id': id,
    'project': {'id': projectId, 'name': projectName, 'my_role': myRole},
    'shoot_date': Dates.iso(shootDate),
    'call_time': callTime,
    'location': location,
    'updated_at': updatedAt.toUtc().toIso8601String(),
    'on_set_all_day': [for (final p in onSetAllDay) p.toJson()],
    'scenes': [for (final s in scenes) s.toJson()],
  };
}
