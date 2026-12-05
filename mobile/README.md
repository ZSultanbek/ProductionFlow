# ProductionFlow: the shoot in your pocket

**A producer of a student film plans the shooting days of a project, sees who and what each day needs, and finds
somewhere to shoot — and the crew reads the same call sheet on their phones.**

The Mobile Development final project (KBTU). It lives in `mobile/` of the ProductionFlow repository; the Go API in
`backend/` is its collection backend, and `client/` is a different client that belongs to another course.

| ![schedule](docs/schedule.png) | ![call sheet](docs/call_sheet.png) | ![locations](docs/locations.png) | ![settings](docs/settings.png) |
|---|---|---|---|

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
With `--split-per-abi` Flutter adds 2000 to the build number of an arm64 APK, so About shows `1.0.0 (2001)`.
Signing is described in [docs/signing.md](docs/signing.md).

## Architecture (five lines)

- `lib/features/<name>/`: model, repository (interface + `Http…` + `Fake…`), ChangeNotifier, screens: `auth`, `days`, `places`, `projects`, `settings`, `about`
- `lib/core/api/`: `ApiClient` (`Uri.https`, 10 s timeout, Bearer token from `SecureStore`), the sealed `ApiException`, `parseOrThrow`
- `lib/main.dart` is the only composition root: it alone names an `Http…` class, and `USE_FAKES=true` swaps in every `Fake…`
- storage: `flutter_secure_storage` (the token), `shared_preferences` (theme, chosen project), JSON files in the documents directory (the places cache)
- `flutter test`: **144 tests** in about 7 s, offline; `tool/check_layers.sh` prints nothing when the layers hold

## Data

| Resource | API | Used for |
|---|---|---|
| shooting days, projects, accounts | the ProductionFlow Go API in `backend/` ([docs/api.md](../docs/api.md)) | the collection: create, read, move, delete; the login |
| places | Photon, `https://photon.komoot.io/api/?q=…` (OpenStreetMap search, no key) | the catalogue: search-as-you-type, cached per search |

No backend SDKs: `package:http` and our own repositories only.

## Team

See [TEAM.md](TEAM.md) for the owner table, the workflow and `git shortlog -sn`; [PROPOSAL.md](PROPOSAL.md) for the
contract. Changes: [CHANGELOG.md](CHANGELOG.md). Packages: [docs/packages.md](docs/packages.md).

## Quality gates

```
dart format .            # no changes
flutter analyze          # No issues found!
flutter test             # 144 tests
tool/check_layers.sh     # no output
```
