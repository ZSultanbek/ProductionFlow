# Team

Mobile Development final project. Two people; every feature has exactly one owner, and every pull request is
reviewed by the other person.

| | GitHub | 
|---|---|
| Magzum | `mkalybek` |
| Zhanibek | `ZSultanbek` |

## Owners

**Proposed split: it becomes the contract when both of us approve the pull request that adds this file.**

| Area | Path | Owner | Reviewer |
|---|---|---|---|
| shooting days (collection) | `mobile/lib/features/days/` | Magzum | Zhanibek |
| places (catalogue) | `mobile/lib/features/places/` | Magzum | Zhanibek |
| auth | `mobile/lib/features/auth/` | Zhanibek | Magzum |
| projects | `mobile/lib/features/projects/` | Zhanibek | Magzum |
| settings, about | `mobile/lib/features/settings/`, `mobile/lib/features/about/` | Zhanibek | Magzum |
| API client, exceptions | `mobile/lib/core/api/` | Magzum | Zhanibek |
| app shell, routes, auth gate | `mobile/lib/core/app/` | Magzum | Zhanibek |
| storage | `mobile/lib/core/storage/` | Zhanibek | Magzum |
| shared widgets | `mobile/lib/core/widgets/` | Zhanibek | Magzum |
| the Go API and its contract | `backend/`, `docs/api.md` | Zhanibek | Magzum |
| release, signing, icon | `mobile/android/`, `mobile/env/`, `mobile/CHANGELOG.md` | Magzum | Zhanibek |

The tests of an area belong to its owner (`mobile/test/` mirrors `mobile/lib/`).

## Backends

| Resource | Base URL | Notes |
|---|---|---|
| collection: shooting days, projects, accounts | local: `http://10.0.2.2:8080` (the emulator's name for this machine; `docker compose up` in the repository root) | our own Go API; contract in `docs/api.md` |
| | production: `https://129-101-113-242.sslip.io` | deployed on 5 Dec 2026: the same API and Postgres 16 with Docker Compose on a VM, HTTPS from Caddy (Let's Encrypt); the API and the database publish no port of their own; `mobile/env/prod.json` points here. `GET /api/health` shows the commit it runs |
| catalogue: places | `https://photon.komoot.io/api/` | public, no key; OpenStreetMap data, © OpenStreetMap contributors |

Postman screenshots of both APIs go to `mobile/docs/` (`postman_days.png`, `postman_places.png`).

## Workflow

- One branch per change, named `feature/<name>`, from `main`. Nobody pushes to `main`.
- A pull request per branch; the other person reviews and merges it. Nobody merges their own pull request.
- Before a pull request: `dart format .`, `flutter analyze`, `flutter test`, `tool/check_layers.sh` (all in
  `mobile/`); for the Go API `go vet ./...` and `go test ./...`.
- Commit messages: imperative, one line, with the area: `mobile: …`, `backend: …`, `docs: …`.
- A change to the API contract updates `docs/api.md` in the same pull request.
- Secrets (the keystore, `android/key.properties`, real passwords) are shared outside git.

## Shortlog

`git shortlog -sn main`, updated before each release. Neither name may be below 35 %.

| Date | Magzum | Zhanibek | Note |
|---|---|---|---|
| 2026-12-05 | 52 | 27 | `main` at 1.1.0, after the mobile branches were merged: Zhanibek is at 34 %, **under the line**, until his commits in the areas above land |
| 2026-12-05 | 0 | 27 | `main` before the mobile branches are merged. Zhanibek commits under two names (`ZSultanbek` 14, `Zhanibek Sultanbek` 13); a `.mailmap` would make them one line |

## Decisions

The ten to fifteen decisions with their owners and the rejected alternatives are in
[docs/decisions.md](docs/decisions.md).
