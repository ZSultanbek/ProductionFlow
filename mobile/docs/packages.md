# Packages (R33)

Data from pub.dev on 2026-12-03. Every package is from a verified publisher and scores 150 or more of 160 pub
points. The app targets Android only; every package supports it.

| Package | Version | Publisher | Last release | Points | Verdict |
|---|---|---|---|---|---|
| http | ^1.6.0 | dart.dev | 2025-11-10 | 160/160 | The Dart team's client. `MockClient` makes `ApiClient` and the repositories testable without a server. |
| provider | ^6.1.5+1 | dash-overflow.net | 2025-08-19 | 150/160 | The course's state management: small, stable, recommended in Flutter's own docs. |
| flutter_secure_storage | ^11.2.0 | steenbakker.dev | 2026-09-16 | 160/160 | Encrypted storage for the token, the only secret the app keeps. |
| shared_preferences | ^2.5.6 | flutter.dev | 2026-10-05 | 160/160 | First-party. Right for small values that are not secret: the theme and the chosen project. |
| path_provider | ^2.1.6 | flutter.dev | 2026-06-15 | 160/160 | First-party. Gives the documents directory for the places cache and the profile photo. |
| url_launcher | ^6.3.3 | flutter.dev | 2026-10-02 | 160/160 | First-party. Opens a place on openstreetmap.org. |
| image_picker | ^1.2.4 | flutter.dev | 2026-10-06 | 160/160 | First-party. The camera, for the profile photo. |
| permission_handler | ^12.0.1 | baseflow.com | 2026-06-01 | 160/160 | The usual way to see every permission status, `permanentlyDenied` included. Held at 12.x: 13.x needs compileSdk 37 and our SDK has 36. |
| package_info_plus | ^10.2.2 | fluttercommunity.dev | 2026-10-01 | 150/160 | The version and build number on the About screen. |
| flutter_launcher_icons (dev) | ^0.14.4 | fluttercommunity.dev | 2025-06-10 | 150/160 | Dev-only generator for the launcher icon; nothing of it ships in the app. |
| flutter_native_splash (dev) | ^2.4.8 | jonhanson.net | 2026-05-29 | 150/160 | Dev-only generator for the native splash, Android 12 included. |
| flutter_lints (dev) | ^6.0.0 | flutter.dev | 2025-05-27 | 160/160 | The lint set the course requires. |

Not used, on purpose: Firebase, `dio`, Riverpod, `go_router`, `intl`. The brief allows `http` and our own
repositories only; two date formats do not need `intl` (`lib/core/dates.dart`).

`pubspec.lock` is committed.
