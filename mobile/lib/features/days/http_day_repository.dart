import 'package:productionflow/core/api/api_client.dart';
import 'package:productionflow/core/api/parse_or_throw.dart';
import 'package:productionflow/features/days/call_sheet.dart';
import 'package:productionflow/features/days/day_draft.dart';
import 'package:productionflow/features/days/day_repository.dart';
import 'package:productionflow/features/days/move_preview.dart';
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

  // The API has no PUT for a day: the date, call time and location change
  // only through preview + apply, so nobody moves a day without seeing who
  // it affects. Both calls carry the same body.
  Map<String, dynamic> _move(String dayId, DayDraft to) => {
    'kind': 'move_shooting_day',
    'shooting_day_id': dayId,
    'to': to.toJson(),
  };

  @override
  Future<MovePreview> previewMove(String dayId, DayDraft to) async {
    final json = await _api.post(
      '/api/changes/preview',
      _move(dayId, to),
      expect: 200,
    );
    return parseOrThrow(
      'move preview',
      () => MovePreview.fromJson(json as Map<String, dynamic>),
    );
  }

  @override
  Future<ShootingDay> applyMove(String dayId, DayDraft to, String token) async {
    final json = await _api.post('/api/changes/apply', {
      ..._move(dayId, to),
      'preview_token': token,
    }, expect: 200);
    return parseOrThrow('applied move', () {
      final body = json as Map<String, dynamic>;
      return ShootingDay.fromJson(body['shooting_day'] as Map<String, dynamic>);
    });
  }

  @override
  Future<void> delete(String dayId) => _api.delete('/api/days/$dayId');
}
