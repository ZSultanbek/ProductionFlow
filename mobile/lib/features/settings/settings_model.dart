import 'package:flutter/foundation.dart';
import 'package:productionflow/core/storage/settings_store.dart';

/// R20: loaded before runApp, so the first frame already has the right theme.
class SettingsModel extends ChangeNotifier {
  SettingsModel(this._store);

  final SettingsStore _store;

  bool dark = false;

  /// The project the app works in; null until one is chosen.
  String? projectId;

  Future<void> load() async {
    dark = await _store.readBool('dark') ?? false;
    projectId = await _store.readString('project');
  }

  Future<void> setProject(String? id) async {
    if (id == projectId) return;
    projectId = id;
    notifyListeners();
    await _store.writeString('project', id);
  }

  Future<void> setDark(bool value) async {
    dark = value;
    notifyListeners();
    await _store.writeBool('dark', value);
  }
}
