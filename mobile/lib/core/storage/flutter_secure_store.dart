import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:productionflow/core/storage/secure_store.dart';

/// Encrypted storage backed by the Android Keystore. The token is the only
/// secret the app keeps, and it never goes to shared_preferences (R29).
class FlutterSecureStore implements SecureStore {
  const FlutterSecureStore();

  static const _storage = FlutterSecureStorage();
  static const _key = 'token';

  @override
  Future<String?> readToken() => _storage.read(key: _key);

  @override
  Future<void> writeToken(String token) =>
      _storage.write(key: _key, value: token);

  @override
  Future<void> deleteToken() => _storage.delete(key: _key);
}
