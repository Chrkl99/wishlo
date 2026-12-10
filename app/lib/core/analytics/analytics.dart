import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/env.dart';
import '../storage/preferences.dart';

part 'analytics.g.dart';

/// Ereignisse für die MVP-Kennzahlen (SPEC „Erfolgsmessung im MVP“):
/// Likes in der ersten Sitzung, Anteil teilender Nutzer, Registrierungen
/// über geteilte Links, Gruppen mit erreichtem Ziel (zusätzlich aus der DB).
abstract final class AnalyticsEvent {
  static const appOpened = 'app_opened';
  static const signupCompleted = 'signup_completed';
  static const videoLiked = 'video_liked';
  static const listShared = 'list_shared';
  static const groupStarted = 'group_started';
  static const groupJoined = 'group_joined';
  static const paymentStarted = 'payment_started';
  static const chatMessageSent = 'chat_message_sent';
  static const uploadPublished = 'upload_published';
}

/// Analyse-Ereignisse. Läuft nur mit Einwilligung; ohne PostHog-Schlüssel als
/// Mock (nur im Debug-Log). Nie personenbezogene Daten in Eigenschaften
/// (keine Namen, E-Mails, Texte) – nur Zähler und Kategorien.
abstract interface class Analytics {
  void capture(String event, [Map<String, Object?> properties = const {}]);
  void identify(String accountId);
  void reset();
}

/// Sendet an PostHog (EU) über die öffentliche Capture-API.
class PostHogAnalytics implements Analytics {
  PostHogAnalytics({
    required this.apiKey,
    required this.host,
    required this.anonymousId,
    HttpClient? client,
  }) : _client = client ?? HttpClient();

  final String apiKey;
  final String host;
  final String anonymousId;
  final HttpClient _client;
  String? _accountId;

  String get distinctId => _accountId ?? anonymousId;

  @override
  void capture(String event, [Map<String, Object?> properties = const {}]) {
    unawaited(_send(event, properties));
  }

  @override
  void identify(String accountId) {
    if (_accountId == accountId) return;
    final previous = distinctId;
    _accountId = accountId;
    // Anonyme Ereignisse vor der Anmeldung (z. B. Link geöffnet) zuordnen
    capture(r'$identify', {r'$anon_distinct_id': previous});
  }

  @override
  void reset() => _accountId = null;

  Future<void> _send(String event, Map<String, Object?> properties) async {
    try {
      final req = await _client.postUrl(Uri.parse('$host/i/v0/e/'));
      req.headers.contentType = ContentType.json;
      req.write(
        jsonEncode({
          'api_key': apiKey,
          'event': event,
          'distinct_id': distinctId,
          'properties': {
            ...properties,
            r'$lib': 'wishlo-flutter',
            'platform': Platform.operatingSystem,
          },
          'timestamp': DateTime.now().toUtc().toIso8601String(),
        }),
      );
      final res = await req.close();
      await res.drain<void>();
    } catch (e) {
      debugPrint('[analytics] $event nicht gesendet: $e');
    }
  }
}

/// Ohne Schlüssel: Ereignisse nur im Log (und für Tests abrufbar).
class MockAnalytics implements Analytics {
  final events = <(String, Map<String, Object?>)>[];
  String? accountId;

  @override
  void capture(String event, [Map<String, Object?> properties = const {}]) {
    events.add((event, properties));
    debugPrint('[analytics:mock] $event $properties');
  }

  @override
  void identify(String accountId) => this.accountId = accountId;

  @override
  void reset() => accountId = null;
}

/// Gibt nur mit Einwilligung weiter und hängt die Sitzungsnummer an.
/// Solange noch nicht gefragt wurde (z. B. während des Onboardings), werden
/// Ereignisse nur im Speicher gehalten: bei „Ja“ gesendet, bei „Nein“ verworfen.
class ConsentedAnalytics implements Analytics {
  ConsentedAnalytics(this._inner, this._consent, this.sessionNumber);

  static const maxBuffered = 20;

  final Analytics _inner;
  final bool? Function() _consent;
  final int sessionNumber;
  final _buffer = <(String, Map<String, Object?>)>[];

  @override
  void capture(String event, [Map<String, Object?> properties = const {}]) {
    final props = {...properties, 'session_number': sessionNumber};
    switch (_consent()) {
      case true:
        _inner.capture(event, props);
      case null when _buffer.length < maxBuffered:
        _buffer.add((event, props));
      default:
        break;
    }
  }

  /// Nach der Entscheidung aufrufen.
  void decided({required bool allowed}) {
    if (allowed) {
      for (final (event, props) in _buffer) {
        _inner.capture(event, props);
      }
    }
    _buffer.clear();
  }

  @override
  void identify(String accountId) {
    if (_consent() == true) _inner.identify(accountId);
  }

  @override
  void reset() => _inner.reset();
}

const _consentKey = 'analytics_consent';
const _sessionKey = 'analytics_sessions';
const _anonKey = 'analytics_anon_id';

/// Einwilligung: null = noch nicht gefragt, sonst ja/nein (jederzeit änderbar).
@Riverpod(keepAlive: true)
class AnalyticsConsent extends _$AnalyticsConsent {
  @override
  bool? build() => ref.watch(sharedPreferencesProvider).getBool(_consentKey);

  Future<void> set(bool allowed) async {
    await ref.read(sharedPreferencesProvider).setBool(_consentKey, allowed);
    state = allowed;
    final analytics = ref.read(analyticsProvider);
    if (analytics is ConsentedAnalytics) analytics.decided(allowed: allowed);
  }
}

/// Zählt App-Starts (1 = erste Sitzung, für „Likes in der ersten Sitzung“).
@Riverpod(keepAlive: true)
int analyticsSession(Ref ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final next = (prefs.getInt(_sessionKey) ?? 0) + 1;
  unawaited(prefs.setInt(_sessionKey, next));
  return next;
}

String _anonymousId(SharedPreferences prefs) {
  final existing = prefs.getString(_anonKey);
  if (existing != null) return existing;
  final r = Random.secure();
  final id = List.generate(
    16,
    (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  unawaited(prefs.setString(_anonKey, id));
  return id;
}

/// Roh-Senke (PostHog oder Mock). In Tests überschreiben.
@Riverpod(keepAlive: true)
Analytics analyticsSink(Ref ref) {
  if (AnalyticsEnv.posthogKey.isEmpty) return MockAnalytics();
  return PostHogAnalytics(
    apiKey: AnalyticsEnv.posthogKey,
    host: AnalyticsEnv.posthogHost,
    anonymousId: _anonymousId(ref.watch(sharedPreferencesProvider)),
  );
}

@Riverpod(keepAlive: true)
Analytics analytics(Ref ref) {
  final sink = ref.watch(analyticsSinkProvider);
  return ConsentedAnalytics(
    sink,
    () => ref.read(analyticsConsentProvider),
    ref.watch(analyticsSessionProvider),
  );
}
