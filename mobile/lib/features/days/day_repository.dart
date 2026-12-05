import 'package:productionflow/features/days/call_sheet.dart';
import 'package:productionflow/features/days/day_draft.dart';
import 'package:productionflow/features/days/move_preview.dart';
import 'package:productionflow/features/days/shooting_day.dart';

abstract interface class DayRepository {
  /// The project's days, by date and then by call time.
  Future<List<ShootingDay>> getAll(String projectId);

  /// The call sheet of one day.
  Future<CallSheet> getById(String dayId);

  /// Producer only. The answer is the saved day, with its id.
  Future<ShootingDay> create(String projectId, DayDraft draft);

  /// Producer only. Writes nothing: who and what moving the day to [to]
  /// would affect. `422 no_change` when [to] is where the day already is.
  Future<MovePreview> previewMove(String dayId, DayDraft to);

  /// Producer only. Applies exactly the move that was previewed; [token] is
  /// from that preview. `409 preview_stale` or `preview_expired` means the
  /// day or its people changed meanwhile: preview again.
  Future<ShootingDay> applyMove(String dayId, DayDraft to, String token);

  /// Producer only, and only a day with no scenes and nobody on set: the
  /// API answers `409 day_not_empty` otherwise.
  Future<void> delete(String dayId);
}
