# ProductionFlow: the shoot in your pocket

**A producer of a student film plans the shooting days of a project, sees who and what each day needs, and finds
somewhere to shoot — and the crew reads the same call sheet on their phones.**

The Mobile Development final project (KBTU). It lives in `mobile/` of the ProductionFlow repository; the Go API in
`backend/` is its collection backend, and `client/` is a different client that belongs to another course.

| ![schedule](docs/schedule.png) | ![who a move affects](docs/affects.png) | ![locations](docs/locations.png) | ![a place](docs/place.png) |
|---|---|---|---|
| the schedule of a project | who a move affects, before it is saved | places, searched as you type | a place and the days planned there |

The main flow in two minutes: [docs/demo.mp4](docs/demo.mp4) (the release build, on fakes).

## Run it

```
cd mobile
flutter pub get
flutter run --dart-define=USE_FAKES=true              # no network at all: the defence mode
flutter run --dart-define-from-file=env/local.json    # the Go API on this machine, see below
flutter run --dart-define-from-file=env/prod.json     # the deployed API
```

With fakes any email signs in; the password `wrong` is rejected and `taken@example.kz` cannot register.

The local API (`env/local.json` points the emulator at `10.0.2.2:8080`):

```
docker compose up --build        # in the repository root: Postgres, migrations, the API on :8080
```

## Build the release

```
flutter build apk --release --split-per-abi --target-platform android-arm64 \
  --obfuscate --split-debug-info=build/symbols --dart-define-from-file=env/prod.json
```

The APK is `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`. Copy it and `build/symbols/` to
`releases/<version>/` (gitignored): the symbols are the only way to read a stack trace from that build.
With `--split-per-abi` Flutter adds 2000 to the build number of an arm64 APK, so About shows `1.1.0 (2002)`.
Signing is described in [docs/signing.md](docs/signing.md).

## Architecture (five lines)

- `lib/features/<name>/`: model, repository (interface + `Http…` + `Fake…`), ChangeNotifier, screens: `auth`, `days`, `places`, `projects`, `settings`, `about`
- `lib/core/api/`: `ApiClient` (`Uri.https`, 10 s timeout, Bearer token from `SecureStore`), the sealed `ApiException`, `parseOrThrow`
- `lib/main.dart` is the only composition root: it alone names an `Http…` class, and `USE_FAKES=true` swaps in every `Fake…`
- storage: `flutter_secure_storage` (the token), `shared_preferences` (theme, chosen project, photo path), JSON files in the documents directory (the places cache)
- `flutter test`: **174 tests** in about 9 s, offline; `tool/check_layers.sh` prints nothing when the layers hold

## Data

| Resource | API | Used for |
|---|---|---|
| shooting days, projects, accounts | the ProductionFlow Go API in `backend/` ([docs/api.md](../docs/api.md)) | the collection: create, read, move, delete; the login |
| places | Photon, `https://photon.komoot.io/api/?q=…` (OpenStreetMap search, no key) | the catalogue: search-as-you-type, cached per search |

No backend SDKs: `package:http` and our own repositories only.

## Team

| Area | Owner | Reviewer |
|---|---|---|
| `days`, `places`, `core/api`, `core/app`, the release | Magzum | Zhanibek |
| `auth`, `projects`, `settings`, `about`, `core/storage`, `core/widgets`, the Go API | Zhanibek | Magzum |

The full table, the workflow and `git shortlog -sn`: [TEAM.md](TEAM.md). The contract: [PROPOSAL.md](PROPOSAL.md).

## Decisions

Fifteen decisions, each with its owner and the alternative we rejected: [docs/decisions.md](docs/decisions.md).

Also: [CHANGELOG.md](CHANGELOG.md) · [docs/packages.md](docs/packages.md) · [docs/trace.md](docs/trace.md) ·
[docs/signing.md](docs/signing.md).

## Quality gates

```
dart format .            # no changes
flutter analyze          # No issues found!
flutter test             # 174 tests
tool/check_layers.sh     # no output
```

No `print()`, no `!` without a comment, no `build()` over 60 lines, no `catch (e) {}`.

## Pre-release checklist (1.1.0)

- [x] applicationId `kz.productionflow.mobile`: `android/app/build.gradle.kts`
- [x] versionCode / versionName come from `flutter.*`; `pubspec.yaml` went from `1.0.0+1` to `1.1.0+2`
- [x] `*.jks`, `*.keystore` and `android/key.properties` are gitignored and were never committed:
      `git log --all --diff-filter=A --name-only | grep -E "jks|keystore|key.properties"` prints nothing
- [x] The release is signed with our upload key: the certificate is in [docs/signing.md](docs/signing.md)
- [ ] The keystore and its passwords are backed up off the laptop
- [x] `fromEnvironment` only in `lib/core/env.dart`; the release is built with `env/prod.json`
- [x] About shows version, build mode, environment and hosts: `lib/features/about/about_screen.dart`,
      `docs/screenshot_about_release.png`
- [x] Own adaptive icon and splash (Android 12 included): `assets/icon/`
- [x] The name is "ProductionFlow"; the manifest asks for `INTERNET` and `CAMERA` only (Android only, so no iOS
      usage strings)
- [x] Built with `--obfuscate --split-debug-info`; the APK and its symbols are archived in `releases/1.1.0+2/`
      (outside git)
- [x] `flutter analyze` 0, `dart format .` clean, 174 tests green, the layer script silent
- [ ] Installed from the APK on a real phone over mobile data (so far: an emulator, see below)
- [ ] GitHub Releases `v1.0.0` and `v1.1.0` published with the arm64 APK (prepared as drafts)
- [ ] Postman screenshots of both APIs in `docs/`

Not done yet, and why:

- `docs/screenshot_about_release.png` is from the release APK built with `USE_FAKES=true` on an **emulator**. It
  has to be replaced with one from a real phone.
- `env/prod.json` points at `productionflow-api.onrender.com`, where the API is **not deployed yet**. Until it is,
  the production build cannot sign in; the release built with `USE_FAKES=true` is the one that can be shown.
