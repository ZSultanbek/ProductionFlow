import 'package:productionflow/core/api/json_field.dart';

/// An account, as the API describes it.
class User {
  const User({
    required this.id,
    required this.email,
    required this.displayName,
  });

  factory User.fromJson(Map<String, dynamic> json) => User(
    id: readField<String>(json, 'id'),
    email: readField<String>(json, 'email'),
    displayName: readField<String>(json, 'display_name'),
  );

  final String id;
  final String email;
  final String displayName;

  User copyWith({String? email, String? displayName}) => User(
    id: id,
    email: email ?? this.email,
    displayName: displayName ?? this.displayName,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'display_name': displayName,
  };
}
