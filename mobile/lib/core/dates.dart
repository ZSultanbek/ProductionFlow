/// Dates as the API writes them and as a person reads them. Two formats do
/// not need a package.
abstract final class Dates {
  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String _two(int n) => n.toString().padLeft(2, '0');

  /// `2026-10-04`: what the API takes and sends as `shoot_date`.
  static String iso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${_two(d.month)}-${_two(d.day)}';

  /// `Sun, 4 Oct 2026`: what a person reads.
  static String long(DateTime d) =>
      '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]} ${d.year}';

  /// `07:30`: a call time is wall-clock, 24 h, and never time-zone converted.
  static String time(int hour, int minute) => '${_two(hour)}:${_two(minute)}';
}
