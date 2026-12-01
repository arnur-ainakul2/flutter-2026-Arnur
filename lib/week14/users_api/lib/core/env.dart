/// The only file that knows the compile-time variable names.
///
/// Values are baked in by `--dart-define` or `--dart-define-from-file`.
/// Nothing here reads a file or `SharedPreferences`: this is a const lookup,
/// which is why it is safe to use anywhere, including `main()`.
abstract final class Env {
  static const host = String.fromEnvironment(
    'API_HOST',
    defaultValue: 'jsonplaceholder.typicode.com',
  );

  static const useFakes = bool.fromEnvironment('USE_FAKES');

  static const name = String.fromEnvironment('ENV', defaultValue: 'local');
}
