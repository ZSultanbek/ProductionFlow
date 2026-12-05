import 'package:flutter/foundation.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/core/storage/secure_store.dart';
import 'package:productionflow/features/auth/auth_repository.dart';
import 'package:productionflow/features/auth/auth_session.dart';
import 'package:productionflow/features/auth/user.dart';

/// R17: owns the sign-in state. No BuildContext here: the auth gate in App
/// listens to [signedIn] and does the navigating.
class AuthModel extends ChangeNotifier {
  AuthModel(this._repo, this._store, {required this.signedIn});

  final AuthRepository _repo;
  final SecureStore _store;

  bool signedIn;
  bool busy = false;

  /// Why the last sign-in failed.
  ApiException? error;

  User? user;

  /// Why [user] could not be loaded after a restart (offline, usually).
  ApiException? userError;

  Future<void> login(String email, String password) =>
      _enter(() => _repo.login(email, password));

  Future<void> register(String name, String email, String password) =>
      _enter(() => _repo.register(name, email, password));

  Future<void> _enter(Future<AuthSession> Function() request) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      final session = await request();
      // R29: the token goes to secure storage and nowhere else.
      await _store.writeToken(session.token);
      user = session.user;
      userError = null;
      signedIn = true;
    } on ApiException catch (e) {
      error = e;
    }
    busy = false;
    notifyListeners();
  }

  /// The Sign out button, and a 401 from the API (ApiClient.onUnauthorized),
  /// end the same way: the token is deleted and the gate shows the login.
  Future<void> signOut() async {
    await _store.deleteToken();
    user = null;
    signedIn = false;
    notifyListeners();
  }

  /// After a restart only the token is known, so ask the API whose it is.
  /// A 401 signs us out through ApiClient; offline we stay signed in and
  /// keep the reason in [userError].
  Future<void> loadUser() async {
    try {
      user = await _repo.me();
      userError = null;
    } on ApiException catch (e) {
      userError = e;
    }
    notifyListeners();
  }
}
