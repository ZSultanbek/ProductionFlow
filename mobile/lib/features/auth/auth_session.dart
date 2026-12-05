import 'package:productionflow/core/api/json_field.dart';
import 'package:productionflow/features/auth/user.dart';

/// What login and register answer with: the token and whose it is.
class AuthSession {
  const AuthSession({
    required this.token,
    required this.expiresAt,
    required this.user,
  });

  factory AuthSession.fromJson(Map<String, dynamic> json) => AuthSession(
    token: readField<String>(json, 'token'),
    expiresAt: DateTime.parse(readField<String>(json, 'expires_at')),
    // The nested object is parsed by its own fromJson.
    user: User.fromJson(readField<Map<String, dynamic>>(json, 'user')),
  );

  final String token;
  final DateTime expiresAt;
  final User user;

  AuthSession copyWith({String? token, DateTime? expiresAt, User? user}) =>
      AuthSession(
        token: token ?? this.token,
        expiresAt: expiresAt ?? this.expiresAt,
        user: user ?? this.user,
      );

  Map<String, dynamic> toJson() => {
    'token': token,
    'expires_at': expiresAt.toUtc().toIso8601String(),
    'user': user.toJson(),
  };
}
