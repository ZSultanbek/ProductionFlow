import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/features/days/day_draft.dart';
import 'package:productionflow/features/days/day_repository.dart';
import 'package:productionflow/features/days/shooting_day.dart';
import 'package:productionflow/features/projects/project.dart';

/// R17: the shooting days of the chosen project. No BuildContext here.
class ScheduleModel extends ChangeNotifier {
  ScheduleModel(this._repo);

  final DayRepository _repo;

  /// Whose days these are; null when no project is chosen.
  Project? project;

  bool loading = false;
  ApiException? error;
  List<ShootingDay> items = const [];

  /// The form's save is in flight; its button is disabled meanwhile.
  bool saving = false;
  ApiException? saveError;

  /// Ids being deleted: each row shows its own spinner (R25).
  Set<String> deleting = const {};

  /// Why the last delete failed.
  ApiException? deleteError;

  // Each load gets a number; the answer to an older load is ignored, or a
  // slow answer for the last project would overwrite the chosen one.
  int _generation = 0;

  /// Called from main.dart whenever the chosen project may have changed.
  void show(Project? next) {
    final same = next?.id == project?.id;
    project = next;
    if (same) return;
    _generation++;
    items = const [];
    error = null;
    loading = false;
    if (next == null) {
      notifyListeners();
    } else {
      unawaited(load());
    }
  }

  Future<void> load() async {
    final current = project;
    if (current == null) return;
    final generation = ++_generation;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final loaded = await _repo.getAll(current.id);
      if (generation != _generation) return;
      items = loaded;
    } on ApiException catch (e) {
      if (generation != _generation) return;
      error = e;
    }
    loading = false;
    notifyListeners();
  }

  /// The saved day, or null with [saveError] set.
  Future<ShootingDay?> create(String projectId, DayDraft draft) async {
    saving = true;
    saveError = null;
    notifyListeners();
    ShootingDay? saved;
    try {
      saved = await _repo.create(projectId, draft);
      // R23: the server's answer goes into the list, in the server's order.
      if (projectId == project?.id) items = _sorted([...items, saved]);
    } on ApiException catch (e) {
      saveError = e;
    }
    saving = false;
    notifyListeners();
    return saved;
  }

  /// A day was moved: the server's answer takes its place, in order.
  void replace(ShootingDay moved) {
    items = _sorted([
      for (final d in items)
        if (d.id == moved.id) moved else d,
    ]);
    notifyListeners();
  }

  /// false with [deleteError] set when the server refused.
  Future<bool> delete(String dayId) async {
    deleting = {...deleting, dayId};
    deleteError = null;
    notifyListeners();
    var deleted = false;
    try {
      await _repo.delete(dayId);
      deleted = true;
    } on NotFoundException {
      deleted = true; // somebody else deleted it first: it is gone either way
    } on ApiException catch (e) {
      deleteError = e;
    }
    if (deleted) items = [...items.where((d) => d.id != dayId)];
    deleting = {...deleting}..remove(dayId);
    notifyListeners();
    return deleted;
  }

  static List<ShootingDay> _sorted(List<ShootingDay> days) =>
      days..sort((a, b) {
        final byDate = a.shootDate.compareTo(b.shootDate);
        return byDate != 0 ? byDate : a.callTime.compareTo(b.callTime);
      });
}
