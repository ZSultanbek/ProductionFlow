import 'package:flutter/foundation.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/core/dates.dart';
import 'package:productionflow/features/days/day_draft.dart';
import 'package:productionflow/features/days/day_repository.dart';
import 'package:productionflow/features/days/move_preview.dart';
import 'package:productionflow/features/days/shooting_day.dart';

/// One move of one day: the preview, then the confirmation. Created with
/// its screen and disposed with it.
class MoveModel extends ChangeNotifier {
  MoveModel(this._repo, this.day, this.to);

  final DayRepository _repo;

  /// The day as it is now, and where it should go.
  final ShootingDay day;
  final DayDraft to;

  bool loading = false;
  ApiException? error;
  MovePreview? preview;

  /// The confirmation is in flight; its button is disabled meanwhile.
  bool applying = false;
  ApiException? applyError;

  /// The server refused the confirmation because the day or its people
  /// changed after the preview; [preview] is the new one.
  bool refreshed = false;

  bool _disposed = false;

  /// R16: what changes, in words, one line per field that differs.
  List<String> get changes => [
    if (Dates.iso(to.shootDate) != Dates.iso(day.shootDate))
      'Date: ${Dates.long(day.shootDate)} → ${Dates.long(to.shootDate)}',
    if (to.callTime != day.callTime)
      'Call time: ${day.callTime} → ${to.callTime}',
    if (to.location != day.location)
      'Location: ${_orNone(day.location)} → ${_orNone(to.location)}',
  ];

  static String _orNone(String location) =>
      location.isEmpty ? 'not set' : location;

  Future<void> load() async {
    loading = true;
    error = null;
    _notify();
    try {
      preview = await _repo.previewMove(day.id, to);
    } on ApiException catch (e) {
      error = e;
    }
    loading = false;
    _notify();
  }

  /// The moved day, or null with [applyError] set, or null with [refreshed]
  /// set when the preview had to be taken again.
  Future<ShootingDay?> apply() async {
    final shown = preview;
    if (shown == null) return null;
    applying = true;
    applyError = null;
    refreshed = false;
    _notify();
    ShootingDay? moved;
    try {
      moved = await _repo.applyMove(day.id, to, shown.token);
    } on ClientErrorException catch (e) {
      if (e.code == 'preview_stale' || e.code == 'preview_expired') {
        // Nothing was written. Show the list as it is now and ask again.
        await load();
        refreshed = error == null;
      } else {
        applyError = e;
      }
    } on ApiException catch (e) {
      applyError = e;
    }
    applying = false;
    _notify();
    return moved;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
