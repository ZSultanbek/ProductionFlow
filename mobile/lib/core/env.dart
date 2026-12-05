/// The only file that calls fromEnvironment (R41). Values are baked in at
/// build time with `--dart-define` or `--dart-define-from-file=env/prod.json`.
abstract final class Env {
  static const name = String.fromEnvironment('ENV', defaultValue: 'local');

  /// Run the whole app on the Fake… repositories: no network at all (F11).
  static const useFakes = bool.fromEnvironment('USE_FAKES');

  /// The ProductionFlow API: login, projects and the shooting days.
  static const apiHost = String.fromEnvironment(
    'API_HOST',
    defaultValue: '10.0.2.2:8080',
  );

  /// Talk plain http to [apiHost]. For a server on the developer's own
  /// machine; main.dart honours it in debug builds only.
  static const apiCleartext = bool.fromEnvironment('API_CLEARTEXT');

  /// The public place search (photon.komoot.io): the catalogue.
  static const placesHost = String.fromEnvironment(
    'PLACES_HOST',
    defaultValue: 'photon.komoot.io',
  );
}
