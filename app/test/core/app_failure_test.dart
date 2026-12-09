import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlo/core/errors/app_failure.dart';

void main() {
  group('AppFailure.from', () {
    test('RLS-Verletzung (42501) wird zu NotAllowed', () {
      const e = PostgrestException(message: 'denied', code: '42501');
      expect(AppFailure.from(e), isA<NotAllowedFailure>());
    });

    test('abgelaufenes JWT wird zu NotSignedIn', () {
      const e = PostgrestException(message: 'jwt expired', code: 'PGRST301');
      expect(AppFailure.from(e), isA<NotSignedInFailure>());
    });

    test('Netzwerkfehler wird zu Network', () {
      expect(
        AppFailure.from(const SocketException('offline')),
        isA<NetworkFailure>(),
      );
    });

    test('Unbekanntes bleibt Unexpected mit Ursache', () {
      final failure = AppFailure.from(StateError('x'));
      expect(failure, isA<UnexpectedFailure>());
      expect((failure as UnexpectedFailure).cause, isA<StateError>());
    });

    test('eigene Datenbank-Codes', () {
      expect(
        AppFailure.from(const PostgrestException(message: 'x', code: 'WL404')),
        isA<NotFoundFailure>(),
      );
      expect(
        AppFailure.from(const PostgrestException(message: 'x', code: 'WL429')),
        isA<RateLimitedFailure>(),
      );
      final invalid = AppFailure.from(
        const PostgrestException(
          message: 'x',
          code: '22023',
          hint: 'invalid_interests',
        ),
      );
      expect((invalid as InvalidInputFailure).hint, 'invalid_interests');
      expect(
        AppFailure.from(const PostgrestException(message: 'x', code: '23505')),
        isA<ConflictFailure>(),
      );
    });

    test('Login-Fehler', () {
      expect(
        AppFailure.from(const AuthException('x', code: 'otp_expired')),
        isA<InvalidCodeFailure>(),
      );
      expect(
        AppFailure.from(
          const AuthException('x', code: 'over_email_send_rate_limit'),
        ),
        isA<RateLimitedFailure>(),
      );
    });

    test('AppFailure bleibt unverändert', () {
      const f = AppFailure.notAllowed();
      expect(AppFailure.from(f), same(f));
    });
  });
}
