/// The API's field rules for a shooting day (docs/api.md), checked beside
/// the field. Each returns the message, or null when the value is fine.
abstract final class DayValidators {
  static String? project(String? id) =>
      id == null ? 'Choose the project' : null;

  static String? date(String? text) =>
      (text ?? '').isEmpty ? 'Choose the date' : null;

  static String? callTime(String? text) =>
      (text ?? '').isEmpty ? 'Choose the call time' : null;

  /// Optional: a day can be planned before the location is known.
  static String? location(String? text) =>
      (text?.trim() ?? '').length > 200 ? 'At most 200 characters' : null;
}
