# Changelog

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/); versions follow
[Semantic Versioning](https://semver.org/).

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

[1.0.0]: https://github.com/ZSultanbek/ProductionFlow/releases/tag/v1.0.0
