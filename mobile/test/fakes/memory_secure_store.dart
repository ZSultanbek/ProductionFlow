import 'package:productionflow/core/storage/secure_store.dart';

/// The token in a field: no platform channel, no disk.
class MemorySecureStore implements SecureStore {
  MemorySecureStore([this.token]);

  String? token;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> writeToken(String value) async => token = value;

  @override
  Future<void> deleteToken() async => token = null;
}
