import 'package:flutter/foundation.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/features/projects/project.dart';
import 'package:productionflow/features/projects/project_repository.dart';

/// R17: owns loading / error / items for my projects. No BuildContext here.
class ProjectsModel extends ChangeNotifier {
  ProjectsModel(this._repo);

  final ProjectRepository _repo;

  bool loading = false;
  ApiException? error;
  List<Project> items = const [];

  /// A create is in flight; the dialog's button is disabled meanwhile.
  bool saving = false;
  ApiException? saveError;

  // Each load gets a number; an answer to an older load is ignored. Without
  // it, signing out during a load would show the last person's projects.
  int _generation = 0;

  Future<void> load() async {
    final generation = ++_generation;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final loaded = await _repo.getAll();
      if (generation != _generation) return;
      items = loaded;
    } on ApiException catch (e) {
      if (generation != _generation) return;
      error = e;
    }
    loading = false;
    notifyListeners();
  }

  /// The created project, or null with [saveError] set.
  Future<Project?> create(String name) async {
    saving = true;
    saveError = null;
    notifyListeners();
    Project? created;
    try {
      created = await _repo.create(name);
      // The server's answer goes into the list, not our guess of it (R23).
      items = [created, ...items];
    } on ApiException catch (e) {
      saveError = e;
    }
    saving = false;
    notifyListeners();
    return created;
  }

  /// The project to work in: the remembered one if it is still mine,
  /// otherwise the newest; null when I have none.
  Project? pick(String? id) {
    for (final project in items) {
      if (project.id == id) return project;
    }
    return items.isEmpty ? null : items.first;
  }

  /// On sign out: nothing of this account stays in memory.
  void clear() {
    _generation++;
    items = const [];
    error = null;
    saveError = null;
    loading = false;
    notifyListeners();
  }
}
