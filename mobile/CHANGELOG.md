# Changelog

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/); versions follow
[Semantic Versioning](https://semver.org/).

## [1.1.1] - 2026-12-05

### Fixed

- Place search without fakes: Photon's public server answers 403 to Dart's default user agent, so the search
  showed "Request rejected (403)". The app now names itself in every request.

### Changed

- The production build talks to the deployed API at `https://129-101-113-242.sslip.io`. Until now
  `env/prod.json` named a host where nothing was deployed, so only the build with `USE_FAKES=true` could sign in.

## [1.1.0] - 2026-12-05

The full scope.

### Added

- Move a shooting day: change its date, call time or location from the call sheet. Before anything is saved,
  the app shows which scenes move with the day and who it affects, each person once with every reason, and how
  many of them will be notified. If the day changed meanwhile, the list is shown again as it is now.
- A place shows the shooting days of the chosen project that are planned there; a tap opens the call sheet.
- Profile photo from the camera, kept across restarts. The permission is asked when the button is pressed; a
  refusal is explained, and "never ask again" offers the system settings.

### Changed

- The time picker opens on the time already in the field.
- The fake shooting days are located at the fake places, so the offline demo shows the join.

### Fixed

- At the largest system font on a small phone the empty and error states were taller than the screen and
  overflowed. They scroll now.

## [1.0.0] - 2026-12-05

The first release: the milestone build. It runs end to end on fakes (`USE_FAKES=true`) and against the real API.

### Added

- Sign in and create an account. The token is kept in secure storage; the app opens signed in after a restart,
  and a 401 from the API or Sign out returns to the login screen.
- Schedule: the shooting days of the chosen project, with loading, error, empty and data states.
- Call sheet of a day: call time, location, the people on set all day and the scenes with who each needs.
  Two columns from 600 px.
- Plan a shooting day: project, date and call time from pickers, an optional location. Leaving with unsaved
  input asks first.
- Delete an empty shooting day, after a confirmation. A day that still has scenes or people is refused with
  the reason.
- Locations: search OpenStreetMap places as you type. Offline, the last saved answer to the same search is
  shown with a stale banner. A grid from 600 px.
- A place: open it on the map, or plan a shooting day there.
- Projects: the list with your role, create a project, choose the one the app works in, copy the invite link.
- Settings: dark mode, kept across restarts. About: version, build mode, environment and hosts.
- Own application id `kz.productionflow.mobile`, launcher icon and splash; a signed, obfuscated arm64 release.

[1.1.1]: https://github.com/ZSultanbek/ProductionFlow/releases/tag/v1.1.1
[1.1.0]: https://github.com/ZSultanbek/ProductionFlow/releases/tag/v1.1.0
[1.0.0]: https://github.com/ZSultanbek/ProductionFlow/releases/tag/v1.0.0
