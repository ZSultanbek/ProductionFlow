# A planted crash, read in thirty seconds (R38)

**Planted:** Photon's answer for Kok-Tobe Park sent `"osm_id": "1296886349"` (a string) instead of a number. To
get the raw crash, the trace comes from a test repository that calls `Place.fromJson` **without** `parseOrThrow`.

```
FormatException: "osm_id" is String, expected num                                       <- 1. the message: which field, what it was, what was expected
#0      readField (package:productionflow/core/api/json_field.dart:9:3)                 <- where it was thrown: our own helper, line 9, column 3 = `throw FormatException(`
#1      new Place.fromJson (package:productionflow/features/places/place.dart:25:14)    <- 2. the first frame that says which data: line 25, column 14 = `readField<num>(properties, 'osm_id')`
#2      PlantedRepo.search (file:///…/test/trace_tmp_test.dart:30:31)
<asynchronous suspension>
#3      PlacesModel.search (package:productionflow/features/places/places_model.dart:56:22)   <- 3. the path: search() catches only ApiException, so this one escaped
<asynchronous suspension>
#4      main.<anonymous closure> (file:///…/test/trace_tmp_test.dart:38:7)
```

- **Which data:** the place Kok-Tobe Park, field `properties.osm_id`.
- **Why the message already names the field:** every field is read through `readField` (`lib/core/api/json_field.dart`).
  A bare `json['osm_id'] as num` would have said only `type 'String' is not a subtype of type 'num' in type cast`,
  and the column in frame #1 would be the only hint.
- **Why #1 is the place it breaks, not the place to fix:** `Place.fromJson` is where the data broke the contract, but
  a model cannot show anything to the user. The fix is one layer up, in the repository: `parseOrThrow`
  (`lib/core/api/parse_or_throw.dart`) turns the `FormatException` into
  `BadResponseException('places: "osm_id" is String, expected num')`. `PlacesModel.search` catches that as an
  `ApiException`, and `ErrorView` shows the generic sentence while the field goes to `log()`.
- **Tests:** `test/features/places/place_test.dart` → "broken coordinates are a BadResponseException naming the
  field"; `test/features/places/http_place_repository_test.dart` → "a body without features is a
  BadResponseException".

A release build is obfuscated, so its traces show `#0 a.b (…)`. They are read back with the symbols archived
beside each APK:

```
flutter symbolize -i trace.txt -d releases/1.1.0+2/symbols/app.android-arm64.symbols
```
