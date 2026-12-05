import 'package:productionflow/core/api/json_field.dart';

/// A person as other objects mention them: the API's ParticipantRef.
class PersonRef {
  const PersonRef({
    required this.id,
    required this.displayName,
    required this.role,
  });

  factory PersonRef.fromJson(Map<String, dynamic> json) => PersonRef(
    id: readField<String>(json, 'id'),
    displayName: readField<String>(json, 'display_name'),
    role: readField<String>(json, 'role'),
  );

  final String id;
  final String displayName;

  /// `producer`, `crew` or `cast`.
  final String role;

  Map<String, dynamic> toJson() => {
    'id': id,
    'display_name': displayName,
    'role': role,
  };
}
