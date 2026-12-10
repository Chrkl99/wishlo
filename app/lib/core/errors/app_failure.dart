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
  const factory AppFailure.invalidCode() = InvalidCodeFailure;
  const factory AppFailure.rateLimited() = RateLimitedFailure;
  const factory AppFailure.notFound() = NotFoundFailure;
  const factory AppFailure.invalidInput([String? hint]) = InvalidInputFailure;
  const factory AppFailure.conflict([String? hint]) = ConflictFailure;
  const factory AppFailure.cancelled() = CancelledFailure;
  const factory AppFailure.unexpected([Object? cause]) = UnexpectedFailure;

  /// Übersetzt Ausnahmen aus Supabase/Netzwerk in einen [AppFailure].
  factory AppFailure.from(Object error) {
    return switch (error) {
      AppFailure() => error,
      SocketException() => const AppFailure.network(),
      AuthException(code: 'otp_expired') => const AppFailure.invalidCode(),
      AuthException(statusCode: '429') => const AppFailure.rateLimited(),
      AuthException(code: final c?) when c.startsWith('over_') =>
        const AppFailure.rateLimited(),
      AuthException() => const AppFailure.notSignedIn(),
      // 42501 = RLS/insufficient_privilege, PGRST301 = JWT ungültig/abgelaufen
      PostgrestException(code: '42501') => const AppFailure.notAllowed(),
      PostgrestException(code: 'PGRST301') => const AppFailure.notSignedIn(),
      // Eigene Codes aus den Datenbank-Funktionen
      PostgrestException(code: 'WL404') => const AppFailure.notFound(),
      PostgrestException(code: 'WL429') => const AppFailure.rateLimited(),
      PostgrestException(code: '22023' || '23514', :final hint) =>
        AppFailure.invalidInput(hint),
      PostgrestException(code: '23505' || 'WL409', :final hint) =>
        AppFailure.conflict(hint),
      FunctionException(:final status, :final details) => _fromFunction(
        status,
        details,
      ),
      _ => AppFailure.unexpected(error),
    };
  }

  /// Edge Functions antworten mit `{code, hint}` und passendem HTTP-Status.
  static AppFailure _fromFunction(int status, Object? details) {
    final map = details is Map ? details : const {};
    final code = map['code'];
    final hint = map['hint'] as String?;
    return switch ((status, code)) {
      (429, _) || (_, 'WL429') => const AppFailure.rateLimited(),
      (404, _) || (_, 'WL404') => const AppFailure.notFound(),
      (401, _) => const AppFailure.notSignedIn(),
      (403, _) || (_, '42501') => const AppFailure.notAllowed(),
      (400 || 422, _) => AppFailure.invalidInput(hint),
      _ => AppFailure.unexpected(details),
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

final class InvalidCodeFailure extends AppFailure {
  const InvalidCodeFailure();
}

final class RateLimitedFailure extends AppFailure {
  const RateLimitedFailure();
}

final class NotFoundFailure extends AppFailure {
  const NotFoundFailure();
}

final class InvalidInputFailure extends AppFailure {
  const InvalidInputFailure([this.hint]);

  /// Maschinenlesbarer Hinweis aus der Datenbank, z. B. `invalid_interests`.
  final String? hint;
}

final class ConflictFailure extends AppFailure {
  const ConflictFailure([this.hint]);

  /// Hinweis aus der Datenbank, z. B. `too_late`, `blocked`, `request`.
  final String? hint;
}

/// Nutzer hat einen Dialog (z. B. Apple/Google) abgebrochen – keine Meldung.
final class CancelledFailure extends AppFailure {
  const CancelledFailure();
}

final class UnexpectedFailure extends AppFailure {
  const UnexpectedFailure([this.cause]);

  final Object? cause;
}

/// Führt [action] aus und übersetzt jede Ausnahme in einen [AppFailure].
Future<T> guard<T>(Future<T> Function() action) async {
  try {
    return await action();
  } catch (e) {
    throw AppFailure.from(e);
  }
}
