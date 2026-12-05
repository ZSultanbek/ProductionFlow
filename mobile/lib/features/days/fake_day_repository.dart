import 'package:productionflow/core/api/api_exception.dart';
import 'package:productionflow/features/days/affected_person.dart';
import 'package:productionflow/features/days/call_sheet.dart';
import 'package:productionflow/features/days/day_draft.dart';
import 'package:productionflow/features/days/day_repository.dart';
import 'package:productionflow/features/days/move_preview.dart';
import 'package:productionflow/features/days/person_ref.dart';
import 'package:productionflow/features/days/sheet_scene.dart';
import 'package:productionflow/features/days/shooting_day.dart';

/// No network, always the same answers (R7). Dead Air has three days, the
/// first with scenes and people; Night Bus has one. [error] fails every call.
class FakeDayRepository implements DayRepository {
  FakeDayRepository({this.error, this.delay = Duration.zero});

  ApiException? error;
  final Duration delay;
  int _created = 0;
  int _previews = 0;

  /// Set it to make the next apply answer `409 preview_stale`, as when
  /// somebody changed the day between the preview and the confirmation.
  bool stalePreviews = false;

  static final _updated = DateTime.utc(2026, 12, 1, 12);
  static const _aisha = PersonRef(
    id: 'pt-aisha',
    displayName: 'Aisha',
    role: 'cast',
  );
  static const _daniyar = PersonRef(
    id: 'pt-daniyar',
    displayName: 'Daniyar',
    role: 'crew',
  );
  static const _scenes = [
    SheetScene(
      id: 's-12a',
      number: '12A',
      description: 'Rooftop argument, dusk',
      participants: [_aisha, _daniyar],
    ),
    SheetScene(
      id: 's-13',
      number: '13',
      description: 'Insert: the note on the table',
      participants: [_aisha],
    ),
  ];

  static const _affected = [
    AffectedPerson(
      id: 'pt-daniyar',
      displayName: 'Daniyar',
      role: 'crew',
      hasAccount: true,
      onDay: true,
      sceneNumbers: ['12A'],
    ),
    AffectedPerson(
      id: 'pt-aisha',
      displayName: 'Aisha',
      role: 'cast',
      hasAccount: true,
      onDay: false,
      sceneNumbers: ['12A', '13'],
    ),
  ];

  final List<ShootingDay> _days = [
    // The locations start with the labels of the fake places, so the
    // "planned here" join has something to show.
    _day(
      'd-1',
      'p-dead-air',
      8,
      '07:30',
      'Kok-Tobe Park, Almaty, upper lot',
      scenes: 2,
    ),
    _day('d-2', 'p-dead-air', 11, '09:00', 'Panfilov Park, Almaty'),
    _day('d-3', 'p-dead-air', 15, '06:45', ''),
    _day('d-4', 'p-night-bus', 20, '21:00', 'Sayran bus station'),
  ];

  static ShootingDay _day(
    String id,
    String projectId,
    int december,
    String callTime,
    String location, {
    int scenes = 0,
  }) => ShootingDay(
    id: id,
    projectId: projectId,
    shootDate: DateTime(2026, 12, december),
    callTime: callTime,
    location: location,
    sceneCount: scenes,
    updatedAt: _updated,
  );

  Future<void> _wait() async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    final failure = error;
    if (failure != null) throw failure;
  }

  ShootingDay _find(String dayId) => _days.firstWhere(
    (d) => d.id == dayId,
    orElse: () => throw const NotFoundException('no shooting day with that id'),
  );

  @override
  Future<List<ShootingDay>> getAll(String projectId) async {
    await _wait();
    return [
      for (final d in _days)
        if (d.projectId == projectId) d,
    ];
  }

  @override
  Future<CallSheet> getById(String dayId) async {
    await _wait();
    final day = _find(dayId);
    final nightBus = day.projectId == 'p-night-bus';
    final busy = day.sceneCount > 0;
    return CallSheet(
      id: day.id,
      projectId: day.projectId,
      projectName: nightBus ? 'Night Bus' : 'Dead Air',
      myRole: nightBus ? 'crew' : 'producer',
      shootDate: day.shootDate,
      callTime: day.callTime,
      location: day.location,
      updatedAt: day.updatedAt,
      onSetAllDay: busy ? const [_daniyar] : const [],
      scenes: busy ? _scenes : const [],
    );
  }

  @override
  Future<ShootingDay> create(String projectId, DayDraft draft) async {
    await _wait();
    final day = ShootingDay(
      id: 'd-new-${++_created}',
      projectId: projectId,
      shootDate: draft.shootDate,
      callTime: draft.callTime,
      location: draft.location,
      sceneCount: 0,
      updatedAt: _updated,
    );
    _days.add(day);
    return day;
  }

  @override
  Future<MovePreview> previewMove(String dayId, DayDraft to) async {
    await _wait();
    final day = _find(dayId);
    if (to.sameAs(day)) {
      throw const ClientErrorException(
        422,
        'the day is already there',
        code: 'no_change',
      );
    }
    final busy = day.sceneCount > 0;
    return MovePreview(
      token: 'preview-${++_previews}',
      scenes: busy ? _scenes : const [],
      people: busy ? _affected : const [],
      willNotifyCount: busy ? 2 : 0,
    );
  }

  @override
  Future<ShootingDay> applyMove(String dayId, DayDraft to, String token) async {
    await _wait();
    final day = _find(dayId);
    // Like the API: only the latest preview of this day may be applied.
    if (token != 'preview-$_previews' || stalePreviews) {
      stalePreviews = false;
      throw const ClientErrorException(
        409,
        'the day changed since the preview',
        code: 'preview_stale',
      );
    }
    final moved = day.copyWith(
      shootDate: to.shootDate,
      callTime: to.callTime,
      location: to.location,
    );
    _days[_days.indexOf(day)] = moved;
    return moved;
  }

  @override
  Future<void> delete(String dayId) async {
    await _wait();
    final day = _find(dayId);
    if (day.sceneCount > 0) {
      throw const ClientErrorException(
        409,
        "move this day's scenes and people off it first",
        code: 'day_not_empty',
      );
    }
    _days.remove(day);
  }
}
