import 'package:productionflow/core/storage/settings_store.dart';

/// Settings in a map: no platform channel, no disk.
class MemorySettingsStore implements SettingsStore {
  MemorySettingsStore([Map<String, Object>? values]) : values = values ?? {};

  final Map<String, Object> values;

  @override
  Future<bool?> readBool(String key) async => values[key] as bool?;

  @override
  Future<void> writeBool(String key, bool value) async => values[key] = value;

  @override
  Future<String?> readString(String key) async => values[key] as String?;

  @override
  Future<void> writeString(String key, String? value) async =>
      value == null ? values.remove(key) : values[key] = value;
}
