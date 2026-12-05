import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/features/auth/auth_repository.dart';
import 'package:productionflow/features/auth/auth_session.dart';
import 'package:productionflow/features/auth/user.dart';

/// No network, always the same answers (R7): any email signs in, the password
/// `wrong` is rejected, and `taken@example.kz` cannot register.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.error, this.delay = Duration.zero});

  /// Set it to make every call fail with it.
  ApiException? error;
  final Duration delay;

  /// How many sign-in requests were sent; a double tap must send one (R26).
  int logins = 0;

  static const madina = User(
    id: 'u-madina',
    email: 'madina@example.kz',
    displayName: 'Madina',
  );

  Future<void> _wait() async {
    // No timer at all without a delay: a test can then simply await a call.
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    final failure = error;
    if (failure != null) throw failure;
  }

  AuthSession _session(User user) => AuthSession(
    token: 'fake-token',
    expiresAt: DateTime.utc(2030),
    user: user,
  );

  @override
  Future<AuthSession> login(String email, String password) async {
    logins++;
    await _wait();
    if (password == 'wrong') throw const UnauthorizedException();
    return _session(madina.copyWith(email: email));
  }

  @override
  Future<AuthSession> register(
    String name,
    String email,
    String password,
  ) async {
    await _wait();
    if (email == 'taken@example.kz') {
      throw const ClientErrorException(
        409,
        'this email already has an account',
        code: 'email_taken',
      );
    }
    return _session(madina.copyWith(email: email, displayName: name));
  }

  @override
  Future<User> me() async {
    await _wait();
    return madina;
  }
}
