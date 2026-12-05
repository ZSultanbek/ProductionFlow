import 'package:productionflow/core/api/api_client.dart';
import 'package:productionflow/core/api/parse_or_throw.dart';
import 'package:productionflow/features/days/call_sheet.dart';
import 'package:productionflow/features/days/day_draft.dart';
import 'package:productionflow/features/days/day_repository.dart';
import 'package:productionflow/features/days/shooting_day.dart';

class HttpDayRepository implements DayRepository {
  HttpDayRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<ShootingDay>> getAll(String projectId) async {
    // One page of 100, the API's maximum: a student film shoots for days,
    // not months. Past that, follow next_cursor here.
    final json = await _api.get('/api/projects/$projectId/days', {
      'limit': '100',
    });
    return parseOrThrow('shooting days', () {
      final list = (json as Map<String, dynamic>)['data'] as List<dynamic>;
      return [
        for (final e in list) ShootingDay.fromJson(e as Map<String, dynamic>),
      ];
    });
  }

  @override
  Future<CallSheet> getById(String dayId) async {
    final json = await _api.get('/api/days/$dayId');
    return parseOrThrow(
      'call sheet',
      () => CallSheet.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<ShootingDay> create(String projectId, DayDraft draft) async {
    final json = await _api.post(
      '/api/projects/$projectId/days',
      draft.toJson(),
    );
    return parseOrThrow(
      'shooting day',
      () => ShootingDay.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<void> delete(String dayId) => _api.delete('/api/days/$dayId');
}
