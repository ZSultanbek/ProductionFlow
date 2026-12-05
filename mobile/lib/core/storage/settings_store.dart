/// Small values that are not secret and must survive a restart (R20, R32).
/// An interface so tests can use an in-memory store.
abstract interface class SettingsStore {
  Future<bool?> readBool(String key);
  Future<void> writeBool(String key, bool value);
  Future<String?> readString(String key);

  /// null removes the key.
  Future<void> writeString(String key, String? value);
}
