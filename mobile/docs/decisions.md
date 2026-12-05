# Decisions (F14)

One line each: what we decided, who owns it, and what we turned down. The owner answers for it at the defence;
the other person is asked about one of them too.

| # | Decision | Rejected alternative | Owner |
|---|---|---|---|
| 1 | The collection lives on our own Go API (`backend/`), reached with `package:http` like any other REST server. | MockAPI.io: flat CRUD with no login and no rules, so it could never refuse to delete a day that still has scenes. | Zhanibek |
| 2 | The catalogue is Photon, a keyless search over OpenStreetMap. | Nominatim, whose usage policy forbids search-as-you-type; Google Places, which needs a key and billing. | Magzum |
| 3 | A shooting day is never saved with a PUT: its date, call time and location change only through preview, then apply. | An edit form that writes straight away: it would skip the screen that says who the move affects, which is the point of the product. | Magzum |
| 4 | When the server answers `409 preview_stale`, `MoveModel` previews again, shows the new list and asks again. | Applying with the fresh token automatically: the producer would confirm a list they never saw. | Magzum |
| 5 | Only an empty day can be deleted; the API answers `409 day_not_empty` and the app shows the reason. | Deleting the day with its scenes: the scenes lose their date and nobody is told. | Magzum |
| 6 | `ApiException` is sealed, and `ErrorView.messageFor` switches over it with no default branch. | One exception class with a status field: a new case would compile and quietly show "Something went wrong". | Magzum |
| 7 | A 401 is handled once: `ApiClient.onUnauthorized` signs out in `AuthModel`, and the gate in `App` goes to the login screen. | Every screen checking for 401 itself: many copies, and one of them forgotten. | Zhanibek |
| 8 | The token is in `flutter_secure_storage`; the theme, the chosen project and the photo path are in `shared_preferences`. | Everything in `shared_preferences`: the token would sit in a plain XML file. | Zhanibek |
| 9 | The offline catalogue is one JSON file per search in the documents directory, owned by the repository; the model only reads `stale`. | Keeping the answers in the ChangeNotifier (gone after a restart) or adding SQLite for a handful of small files. | Magzum |
| 10 | The search waits 400 ms after the last key and numbers its requests, so an old answer never replaces a newer one. | A request per key press (throttled, answers out of order) or filtering a list fetched whole (Photon has no "all"). | Magzum |
| 11 | A place and its shooting days are joined by text in `PlaceUsage`: the day's location starts with the place's label. | A place id stored on the day: exact, but a new column and a contract change in the API for a list of a few rows. | Magzum |
| 12 | The chosen project is a setting; `main.dart` wires it to the schedule, so every screen sees the same project. | Passing the project id through every route: the Locations tab would not know where a new day belongs. | Zhanibek |
| 13 | `main.dart` is the only composition root, and the fakes live in `lib/`, so a release built with `USE_FAKES=true` is the fallback for the demo. | Fakes only under `test/` (no offline demo) or a service locator (dependencies hidden from the reader). | Magzum |
| 14 | The profile photo stays on the phone, and the camera permission is asked at the tap, with every answer handled. | Uploading it as an avatar (the API hosts no media, by its scope) or asking for the camera at start-up. | Zhanibek |
| 15 | Android only: one signed, obfuscated arm64 APK per version, with its symbols archived beside it. | A universal APK (three times the size for ABIs nobody installs) or an iOS build (out of scope, no signing account). | Magzum |
