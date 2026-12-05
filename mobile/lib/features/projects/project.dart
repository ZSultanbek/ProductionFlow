import 'package:productionflow/core/api/json_field.dart';

/// One film production, as seen by the signed-in person.
class Project {
  const Project({
    required this.id,
    required this.name,
    required this.myRole,
    required this.createdAt,
    this.inviteCode,
    this.inviteUrl,
  });

  factory Project.fromJson(Map<String, dynamic> json) => Project(
    id: readField<String>(json, 'id'),
    name: readField<String>(json, 'name'),
    myRole: readField<String>(json, 'my_role'),
    createdAt: DateTime.parse(readField<String>(json, 'created_at')),
    // The API sends both as null unless I am the producer.
    inviteCode: readField<String?>(json, 'invite_code'),
    inviteUrl: readField<String?>(json, 'invite_url'),
  );

  final String id;
  final String name;

  /// `producer`, `crew` or `cast`.
  final String myRole;
  final DateTime createdAt;
  final String? inviteCode;
  final String? inviteUrl;

  /// R16: decided here, not in build(). Only a producer may add, move or
  /// delete shooting days; the server enforces the same rule with a 403.
  bool get canEdit => myRole == 'producer';

  Project copyWith({String? name, String? myRole}) => Project(
    id: id,
    name: name ?? this.name,
    myRole: myRole ?? this.myRole,
    createdAt: createdAt,
    inviteCode: inviteCode,
    inviteUrl: inviteUrl,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'my_role': myRole,
    'created_at': createdAt.toUtc().toIso8601String(),
    'invite_code': inviteCode,
    'invite_url': inviteUrl,
  };
}
