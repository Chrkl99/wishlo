import 'dart:io';

import 'package:firebase_core/firebase_core.dart';

/// Konfiguration aus `--dart-define` bzw. `--dart-define-from-file=.env`.
/// Secrets gehören nie ins Repo (siehe `.env.example`).
abstract final class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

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

/// Firebase Cloud Messaging (Push). Ohne Werte: Mock, keine Pushes.
/// Werte aus der Firebase-Konsole (Projekteinstellungen → Apps).
abstract final class PushEnv {
  static const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const senderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );
  static const androidAppId = String.fromEnvironment('FIREBASE_ANDROID_APP_ID');
  static const iosAppId = String.fromEnvironment('FIREBASE_IOS_APP_ID');
  static const iosBundleId = String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID');

  static bool get enabled =>
      apiKey.isNotEmpty &&
      projectId.isNotEmpty &&
      senderId.isNotEmpty &&
      (Platform.isIOS ? iosAppId.isNotEmpty : androidAppId.isNotEmpty);

  static FirebaseOptions get options => FirebaseOptions(
    apiKey: apiKey,
    appId: Platform.isIOS ? iosAppId : androidAppId,
    messagingSenderId: senderId,
    projectId: projectId,
    iosBundleId: iosBundleId.isEmpty ? null : iosBundleId,
  );
}

/// PostHog (EU) und Sentry. Ohne Werte: Mock (nur Debug-Log), siehe
/// docs/TODO-keys.md.
abstract final class AnalyticsEnv {
  static const posthogKey = String.fromEnvironment('POSTHOG_KEY');
  static const posthogHost = String.fromEnvironment(
    'POSTHOG_HOST',
    defaultValue: 'https://eu.i.posthog.com',
  );
  static const sentryDsn = String.fromEnvironment('SENTRY_DSN');
  static const sentryEnvironment = String.fromEnvironment(
    'SENTRY_ENVIRONMENT',
    defaultValue: 'development',
  );
}
