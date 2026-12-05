/// Reads `json[key]` as [T]; ask for `T?` when the API may send null.
///
/// A missing key or a wrong type throws a FormatException that names the
/// field (R15). A bare `json[key] as num` would only say "String is not a
/// subtype of num", and nobody could tell which of twelve fields it was.
T readField<T>(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is T) return value;
  throw FormatException('"$key" is ${value.runtimeType}, expected $T');
}

/// Reads `json[key]` as a date or an instant. Same reason as [readField]:
/// a bare DateTime.parse says "Invalid date format" and not which field.
DateTime readDate(Map<String, dynamic> json, String key) {
  final text = readField<String>(json, key);
  final date = DateTime.tryParse(text);
  if (date == null) throw FormatException('"$key" is not a date: $text');
  return date;
}
