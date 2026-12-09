import 'package:flutter_test/flutter_test.dart';
import 'package:wishlo/core/router/app_gate.dart';
import 'package:wishlo/core/router/app_router.dart';
import 'package:wishlo/core/router/app_routes.dart';
import 'package:wishlo/core/router/pending_link.dart';

void main() {
  test('nicht angemeldet: alles außer Login führt zum Login', () {
    expect(redirectFor(AppGate.signedOut, AppRoutes.feed), AppRoutes.login);
    expect(redirectFor(AppGate.signedOut, AppRoutes.login), isNull);
    expect(redirectFor(AppGate.signedOut, AppRoutes.verifyCode), isNull);
  });

  test('ohne Onboarding: immer ins Onboarding', () {
    expect(
      redirectFor(AppGate.needsOnboarding, AppRoutes.feed),
      AppRoutes.onboarding,
    );
    expect(redirectFor(AppGate.needsOnboarding, AppRoutes.onboarding), isNull);
  });

  test('fertig: Einstiegsseiten führen in den Feed, alles andere bleibt', () {
    expect(redirectFor(AppGate.ready, AppRoutes.login), AppRoutes.feed);
    expect(redirectFor(AppGate.ready, AppRoutes.onboarding), AppRoutes.feed);
    expect(redirectFor(AppGate.ready, AppRoutes.splash), AppRoutes.feed);
    expect(redirectFor(AppGate.ready, AppRoutes.friends), isNull);
  });

  test('laden oder Fehler: Ladebildschirm', () {
    expect(redirectFor(AppGate.loading, AppRoutes.feed), AppRoutes.splash);
    expect(redirectFor(AppGate.error, AppRoutes.splash), isNull);
  });

  test('geteilter Link vor der Anmeldung wird nach dem Login geöffnet', () {
    final pending = PendingLink();
    const link = '/l/token-0123456789abcdef0123456789abcdef';
    expect(redirectFor(AppGate.loading, link, pending), AppRoutes.splash);
    expect(redirectFor(AppGate.signedOut, link, pending), AppRoutes.login);
    expect(
      redirectFor(AppGate.needsOnboarding, link, pending),
      AppRoutes.onboarding,
    );
    expect(pending.location, link);
    // nach Onboarding: zum Link statt in den Feed, und nur einmal
    expect(redirectFor(AppGate.ready, AppRoutes.onboarding, pending), link);
    expect(
      redirectFor(AppGate.ready, AppRoutes.login, pending),
      AppRoutes.feed,
    );
  });

  test('angemeldet: Link öffnet direkt', () {
    final pending = PendingLink();
    expect(redirectFor(AppGate.ready, '/l/abc', pending), isNull);
    expect(pending.location, isNull);
  });
}
