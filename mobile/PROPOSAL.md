# Proposal: ProductionFlow mobile

Mobile Development, KBTU, final project. Pair: Magzum (`mkalybek`) and Zhanibek (`ZSultanbek`).

**Status: draft, waiting for the instructor's approval.** Scope changes after approval are written at the bottom
of this file.

## The user and the sentence

A producer of a student film plans the shooting days of a project, sees who and what each day needs, and finds
somewhere to shoot — and the crew reads the same call sheet on their phones.

The problem is ours: a student shoot is run through a chat and a spreadsheet, and when a day moves nobody can
say who is affected.

## Features

Each is a folder under `mobile/lib/features/` with its model, repository, ChangeNotifier, screens and tests.

| Feature | What it does | Owner |
|---|---|---|
| `days` | the collection: the schedule, the call sheet, plan / move / delete a shooting day | Magzum |
| `places` | the catalogue: search places to shoot, offline cache, plan a day at a place | Magzum |
| `auth` | sign in, register, the token, the auth gate | Zhanibek |
| `projects` | my projects, create one, choose the one to work in | Zhanibek |
| `settings` + `about` | dark mode, profile photo, sign out; version and environment | Zhanibek |

## Screens

| # | Screen | Shows | States |
|---|---|---|---|
| 1 | Login | sign in, or create an account | validation beside the field, busy, error |
| 2 | Schedule | the shooting days of the chosen project | loading, error + Retry, empty + action, data |
| 3 | Call sheet | one day: call time, location, people, scenes | loading, error, "gone, go back", data |
| 4 | Day form | project, date, call time, location | validation, busy, asks before discarding |
| 5 | Move a day (v1.1) | who and what the move affects, before it is confirmed | loading, error, stale preview, data |
| 6 | Locations | places found for the search | loading, error, empty + action, data, stale |
| 7 | Place | one place, the map link, the days planned there | data |
| 8 | Projects | my projects and my role in each | loading, error, empty + action, data |
| 9 | Settings | account, dark mode, photo, sign out | data |
| 10 | About | version, build mode, environment, hosts | data |

First launch: Login → Create an account → an empty Schedule that says "you are not in a project yet" and offers
"Create your first project" → an empty schedule that offers "Plan the first day".

## Data

- **Collection (CRUD):** shooting days on the ProductionFlow API, our own Go server in `backend/` of this
  repository (contract: `docs/api.md`). It is a real HTTP JSON API with a login that returns a JWT, cursor
  paging and an error envelope; the app talks to it with `package:http` and our own repositories only. A
  local instance runs with `docker compose up`. *We ask for approval to use it in place of a mock service.*
- **Catalogue (public):** Photon, `https://photon.komoot.io/api/?q=…&limit=…` — a keyless search over
  OpenStreetMap that returns GeoJSON.
- **Models:** `ShootingDay(id, projectId, shootDate, callTime, location, sceneCount, updatedAt)`, with the
  nested `CallSheet(project{…}, onSetAllDay[PersonRef], scenes[SheetScene{participants[PersonRef]}])`;
  `Place(osmType, osmId, kind, name?, street?, houseNumber?, city?, country?, point{lat, lon})` — nested
  `properties` and `geometry`, five nullable fields.
- **Join:** the shooting days planned at a place, shown on the Place screen: a model over both resources.
- **The list that grows:** search-as-you-type on Locations, debounced, against Photon's own `q`.

## Storage and device

- token → `flutter_secure_storage`
- theme, chosen project, profile photo path → `shared_preferences`
- places found per search → JSON files in the documents directory (the offline catalogue)
- device feature: the camera, for the profile photo, behind a runtime permission

## Split

| Person | Features | Shared code | Demos |
|---|---|---|---|
| Magzum | `days`, `places` | `core/api`, `core/app`, the release | plan a day at a place, move it, delete it |
| Zhanibek | `auth`, `projects`, `settings`, `about` | `core/storage`, `core/widgets`, the Go API | first launch: register → project → settings |

The full table with reviewers is in [TEAM.md](TEAM.md).

## Risks

1. **The Go API is not reachable from a phone on mobile data** (it is not deployed yet). Then: deploy it to the
   free host planned in `docs/architecture.md` §6; until then the demo runs on the release built with
   `USE_FAKES=true`, which covers every screen.
2. **Photon throttles or changes its answer.** Then: the debounce keeps us at one request per pause, a bad
   answer becomes a `BadResponseException` with the field in the log, and the last answer to each search is
   served from the file cache.

## Scope changes after approval

None yet.
