import 'package:flutter/foundation.dart';
import 'package:productionflow/core/storage/settings_store.dart';

/// R20: loaded before runApp, so the first frame already has the right theme.
class SettingsModel extends ChangeNotifier {
  SettingsModel(this._store);

  final SettingsStore _store;

  bool dark = false;

  /// The project the app works in; null until one is chosen.
  String? projectId;

  /// Absolute path of the profile photo in the documents directory; null
  /// until one is taken.
  // ponytail: the photo belongs to the phone, not the account (the API has
  // no avatar). Key it by user id if two people ever share a phone.
  String? photoPath;

  Future<void> load() async {
    dark = await _store.readBool('dark') ?? false;
    projectId = await _store.readString('project');
    photoPath = await _store.readString('photo');
  }

  Future<void> setPhotoPath(String path) async {
    photoPath = path;
    notifyListeners();
    await _store.writeString('photo', path);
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
