import 'package:productionflow/core/api/api_client.dart';
import 'package:productionflow/core/api/parse_or_throw.dart';
import 'package:productionflow/features/auth/auth_session.dart';
import 'package:productionflow/features/auth/user.dart';

abstract interface class AuthRepository {
  Future<AuthSession> login(String email, String password);
  Future<AuthSession> register(String name, String email, String password);

  /// Whose token is stored. A 401 here means it is no longer good.
  Future<User> me();
}

class HttpAuthRepository implements AuthRepository {
  HttpAuthRepository(this._api);

  final ApiClient _api;

  @override
  Future<AuthSession> login(String email, String password) async {
    final json = await _api.post('/api/auth/login', {
      'email': email,
      'password': password,
    }, expect: 200);
    return parseOrThrow(
      'login',
      () => AuthSession.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<AuthSession> register(
    String name,
    String email,
    String password,
  ) async {
    final json = await _api.post('/api/auth/register', {
      'display_name': name,
      'email': email,
      'password': password,
    });
    return parseOrThrow(
      'register',
      () => AuthSession.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<User> me() async {
    final json = await _api.get('/api/me');
    return parseOrThrow('me', () {
      final body = json as Map<String, dynamic>;
      return User.fromJson(body['user'] as Map<String, dynamic>);
    });
  }
}
