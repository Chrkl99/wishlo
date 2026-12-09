/// Konfiguration aus `--dart-define` bzw. `--dart-define-from-file=.env`.
/// Secrets gehören nie ins Repo (siehe `.env.example`).
abstract final class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const sentryDsn = String.fromEnvironment('SENTRY_DSN');
  static const posthogKey = String.fromEnvironment('POSTHOG_KEY');

  /// Apple-Login erst einschalten, wenn Service-ID und Key in Supabase stehen.
  static const appleSignInEnabled = bool.fromEnvironment(
    'APPLE_SIGN_IN_ENABLED',
  );

  /// Web-Client-ID (für das ID-Token an Supabase) und iOS-Client-ID.
  static const googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );
  static const googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
  );

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
  static bool get googleSignInEnabled => googleWebClientId.isNotEmpty;
}

/// Video- und Link-Einstellungen (ohne Secrets, mit Standardwerten).
abstract final class MediaEnv {
  static const muxStreamBase = String.fromEnvironment(
    'MUX_STREAM_BASE',
    defaultValue: 'https://stream.mux.com',
  );

  /// Testvideo für Seed-Daten ("mock-…"), bis echte Uploads über Mux laufen.
  static const mockVideoUrl = String.fromEnvironment(
    'MOCK_VIDEO_URL',
    defaultValue: 'https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8',
  );

  /// Basis für geteilte Links (Web-Ansicht kommt in Meilenstein 5).
  static const shareBaseUrl = String.fromEnvironment(
    'SHARE_BASE_URL',
    defaultValue: 'https://wishlo.app',
  );
}
