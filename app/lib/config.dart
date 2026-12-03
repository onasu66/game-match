/// API base URL.
///
/// Default is the production Worker so a plain `flutter run` / release build
/// can play end-to-end without a local API. Override for local/dev:
/// - Local API: `--dart-define=API_BASE=http://127.0.0.1:8787`
/// - Android emulator → host: `--dart-define=API_BASE=http://10.0.2.2:8787`
const String kApiBase = String.fromEnvironment(
  'API_BASE',
  defaultValue: 'https://game-match-api.0v09979.workers.dev',
);
