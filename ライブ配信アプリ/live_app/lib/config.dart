/// API base URL (shared game-match Worker by default for production demos).
/// Override: --dart-define=API_BASE=http://127.0.0.1:8787
const String kApiBase = String.fromEnvironment(
  'API_BASE',
  defaultValue: 'https://game-match-api.0v09979.workers.dev',
);

/// Product brand shown as hero-level wordmark.
const String kBrandName = 'ライブ配信';
