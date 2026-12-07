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

/// Public legal / support pages served by the Worker (open in external browser).
String get kPrivacyUrl => '$kApiBase/privacy';
String get kTermsUrl => '$kApiBase/terms';
String get kSupportUrl => '$kApiBase/support';

/// Ops contact — single app-side constant. Keep in sync with Worker
/// `SUPPORT_EMAIL` / wrangler `[vars]` (placeholder until a real inbox is set).
const String kSupportEmail = String.fromEnvironment(
  'SUPPORT_EMAIL',
  defaultValue: 'support@example.invalid',
);

String get kSupportMailto => 'mailto:$kSupportEmail';
