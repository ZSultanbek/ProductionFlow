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
