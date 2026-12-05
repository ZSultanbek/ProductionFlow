import 'package:productionflow/features/auth/auth_session.dart';
import 'package:productionflow/features/auth/user.dart';

abstract interface class AuthRepository {
  Future<AuthSession> login(String email, String password);
  Future<AuthSession> register(String name, String email, String password);

  /// Whose token is stored. A 401 here means it is no longer good.
  Future<User> me();
}
