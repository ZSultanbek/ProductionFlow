import 'package:productionflow/core/storage/settings_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// shared_preferences: right for a theme or a chosen project, wrong for the
/// token (that is FlutterSecureStore).
class PrefsSettingsStore implements SettingsStore {
  PrefsSettingsStore(this._prefs);

  final SharedPreferencesAsync _prefs;

  @override
  Future<bool?> readBool(String key) => _prefs.getBool(key);

  @override
  Future<void> writeBool(String key, bool value) => _prefs.setBool(key, value);

  @override
  Future<String?> readString(String key) => _prefs.getString(key);

  @override
  Future<void> writeString(String key, String? value) =>
      value == null ? _prefs.remove(key) : _prefs.setString(key, value);
}
