import 'package:productionflow/core/dates.dart';
import 'package:productionflow/features/days/shooting_day.dart';

/// What the form sends to plan a day, or to move one. The server adds the
/// id and the rest.
class DayDraft {
  const DayDraft({
    required this.shootDate,
    required this.callTime,
    required this.location,
  });

  final DateTime shootDate;
  final String callTime;
  final String location;

  /// true when moving [day] to this draft would change nothing.
  bool sameAs(ShootingDay day) =>
      Dates.iso(shootDate) == Dates.iso(day.shootDate) &&
      callTime == day.callTime &&
      location == day.location;

  Map<String, dynamic> toJson() => {
    'shoot_date': Dates.iso(shootDate),
    'call_time': callTime,
    'location': location,
  };
}
