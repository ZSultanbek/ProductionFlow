import 'package:productionflow/core/dates.dart';

/// What the form sends to plan a day. The server adds the id and the rest.
class DayDraft {
  const DayDraft({
    required this.shootDate,
    required this.callTime,
    required this.location,
  });

  final DateTime shootDate;
  final String callTime;
  final String location;

  Map<String, dynamic> toJson() => {
    'shoot_date': Dates.iso(shootDate),
    'call_time': callTime,
    'location': location,
  };
}
