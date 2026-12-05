/// Where the token lives. An interface so tests can use an in-memory store.
abstract interface class SecureStore {
  Future<String?> readToken();
  Future<void> writeToken(String token);
  Future<void> deleteToken();
}
