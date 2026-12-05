import 'package:productionflow/core/api/json_field.dart';
import 'package:productionflow/core/dates.dart';

/// One day of the shoot: the entity everything else hangs on.
class ShootingDay {
  const ShootingDay({
    required this.id,
    required this.projectId,
    required this.shootDate,
    required this.callTime,
    required this.location,
    required this.sceneCount,
    required this.updatedAt,
  });

  factory ShootingDay.fromJson(Map<String, dynamic> json) => ShootingDay(
    id: readField<String>(json, 'id'),
    projectId: readField<String>(json, 'project_id'),
    shootDate: readDate(json, 'shoot_date'),
    callTime: readField<String>(json, 'call_time'),
    location: readField<String>(json, 'location'),
    // R14: a JSON number is read as num; it may arrive as 3 or as 3.0.
    sceneCount: readField<num>(json, 'scene_count').toInt(),
    updatedAt: readDate(json, 'updated_at'),
  );

  final String id;
  final String projectId;

  /// A calendar date: midnight, local, never converted.
  final DateTime shootDate;

  /// Wall-clock `HH:MM`. Kept as text: it is not an instant.
  final String callTime;
  final String location;
  final int sceneCount;
  final DateTime updatedAt;

  /// R16: the line under the date, decided here and not in build().
  String get summary => [
    'Call $callTime',
    if (location.isNotEmpty) location,
    sceneCount == 1 ? '1 scene' : '$sceneCount scenes',
  ].join(' · ');

  ShootingDay copyWith({
    DateTime? shootDate,
    String? callTime,
    String? location,
    int? sceneCount,
    DateTime? updatedAt,
  }) => ShootingDay(
    id: id,
    projectId: projectId,
    shootDate: shootDate ?? this.shootDate,
    callTime: callTime ?? this.callTime,
    location: location ?? this.location,
    sceneCount: sceneCount ?? this.sceneCount,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'project_id': projectId,
    'shoot_date': Dates.iso(shootDate),
    'call_time': callTime,
    'location': location,
    'scene_count': sceneCount,
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };
}
