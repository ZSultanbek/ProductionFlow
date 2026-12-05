import 'package:flutter/foundation.dart';
import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/features/days/call_sheet.dart';
import 'package:productionflow/features/days/day_repository.dart';

/// One call sheet. Created with its screen and disposed with it.
class DayDetailModel extends ChangeNotifier {
  DayDetailModel(this._repo, this.dayId);

  final DayRepository _repo;
  final String dayId;

  bool loading = false;
  ApiException? error;
  CallSheet? sheet;

  // The screen can be closed while the request is in flight; notifying a
  // disposed ChangeNotifier throws.
  bool _disposed = false;

  Future<void> load() async {
    loading = true;
    error = null;
    _notify();
    try {
      sheet = await _repo.getById(dayId);
    } on ApiException catch (e) {
      error = e;
    }
    loading = false;
    _notify();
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
