import 'package:flutter/foundation.dart';
import 'package:productionflow/core/storage/settings_store.dart';

/// R20: loaded before runApp, so the first frame already has the right theme.
class SettingsModel extends ChangeNotifier {
  SettingsModel(this._store);

  final SettingsStore _store;

  bool dark = false;

  Future<void> load() async {
    dark = await _store.readBool('dark') ?? false;
  }

  Future<void> setDark(bool value) async {
    dark = value;
    notifyListeners();
    await _store.writeBool('dark', value);
  }
}
