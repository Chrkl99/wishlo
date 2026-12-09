import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Einheitlicher Fehlertyp für die App. Repositories übersetzen Ausnahmen in
/// [AppFailure]; die Oberfläche zeigt dazu einen i18n-Text (siehe
/// `app_failure_message.dart`), nie die technische Meldung.
sealed class AppFailure implements Exception {
  const AppFailure();

  const factory AppFailure.network() = NetworkFailure;
  const factory AppFailure.notAllowed() = NotAllowedFailure;
  const factory AppFailure.notSignedIn() = NotSignedInFailure;
  const factory AppFailure.notConfigured() = NotConfiguredFailure;
  const factory AppFailure.unexpected([Object? cause]) = UnexpectedFailure;

  /// Übersetzt Ausnahmen aus Supabase/Netzwerk in einen [AppFailure].
  factory AppFailure.from(Object error) {
    return switch (error) {
      AppFailure() => error,
      SocketException() => const AppFailure.network(),
      AuthException() => const AppFailure.notSignedIn(),
      // 42501 = insufficient_privilege (RLS), PGRST301 = JWT ungültig/abgelaufen
      PostgrestException(code: '42501') => const AppFailure.notAllowed(),
      PostgrestException(code: 'PGRST301') => const AppFailure.notSignedIn(),
      _ => AppFailure.unexpected(error),
    };
  }
}

final class NetworkFailure extends AppFailure {
  const NetworkFailure();
}

final class NotAllowedFailure extends AppFailure {
  const NotAllowedFailure();
}

final class NotSignedInFailure extends AppFailure {
  const NotSignedInFailure();
}

final class NotConfiguredFailure extends AppFailure {
  const NotConfiguredFailure();
}

final class UnexpectedFailure extends AppFailure {
  const UnexpectedFailure([this.cause]);

  final Object? cause;
}
