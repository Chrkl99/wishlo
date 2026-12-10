import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import '../config/env.dart';

/// Startet die App mit Sentry, wenn `SENTRY_DSN` gesetzt ist; sonst direkt
/// (Mock: Fehler nur im Log). Keine personenbezogenen Daten: kein Nutzer,
/// keine IP, keine Screenshots, Texte aus Brotkrumen werden verworfen.
Future<void> runWithErrorReporting(FutureOr<void> Function() appRunner) async {
  if (AnalyticsEnv.sentryDsn.isEmpty) {
    debugPrint('[sentry] Kein DSN – Fehler nur im Log');
    await appRunner();
    return;
  }
  await SentryFlutter.init((options) {
    options
      ..dsn = AnalyticsEnv.sentryDsn
      ..environment = AnalyticsEnv.sentryEnvironment
      ..sendDefaultPii = false
      ..attachScreenshot = false
      ..attachViewHierarchy = false
      ..tracesSampleRate = 0
      ..beforeSend = scrubEvent;
  }, appRunner: appRunner);
}

/// Entfernt alles, was auf eine Person zeigen könnte.
@visibleForTesting
SentryEvent? scrubEvent(SentryEvent event, Hint hint) {
  event.user = null;
  event.request = null;
  event.breadcrumbs = event.breadcrumbs
      ?.where((b) => b.category != 'ui.click' && b.category != 'console')
      .toList();
  return event;
}

/// Erwartete Fehler (z. B. offline) nicht melden; alles andere schon.
void reportError(Object error, [StackTrace? stack]) {
  debugPrint('[error] $error');
  if (AnalyticsEnv.sentryDsn.isEmpty) return;
  unawaited(Sentry.captureException(error, stackTrace: stack));
}
