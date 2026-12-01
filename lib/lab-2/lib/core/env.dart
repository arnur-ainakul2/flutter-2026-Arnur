/// The only file that knows the compile-time variable names.
///
/// Every host and the environment name enter the app here and nowhere else:
/// `grep -rn fromEnvironment lib/` must print only this file.
abstract final class Env {
  static const catalogueHost = String.fromEnvironment(
    'CATALOGUE_HOST',
    defaultValue: 'restcountries.com',
  );

  static const tripsHost = String.fromEnvironment(
    'TRIPS_HOST',
    defaultValue: 'api.restful-api.dev',
  );

  static const useFakes = bool.fromEnvironment('USE_FAKES');

  static const name = String.fromEnvironment('ENV', defaultValue: 'local');

  /// The host the About screen shows first: the catalogue is the bigger API.
  static const host = catalogueHost;
}
