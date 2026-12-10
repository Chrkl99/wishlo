import 'package:flutter_test/flutter_test.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:wishlo/core/analytics/analytics.dart';
import 'package:wishlo/core/monitoring/error_reporting.dart';
import 'package:wishlo/features/settings/domain/account.dart';

void main() {
  group('ConsentedAnalytics', () {
    test('ohne Entscheidung gepuffert, bei Ja gesendet', () {
      final sink = MockAnalytics();
      bool? consent;
      final a = ConsentedAnalytics(sink, () => consent, 3);
      a.capture(AnalyticsEvent.signupCompleted, {'via': 'shared_list'});
      a.identify('p1');
      expect(sink.events, isEmpty);
      expect(sink.accountId, isNull);
      consent = true;
      a.decided(allowed: true);
      expect(sink.events.single.$1, AnalyticsEvent.signupCompleted);
      expect(sink.events.single.$2, {
        'via': 'shared_list',
        'session_number': 3,
      });
      a.capture(AnalyticsEvent.videoLiked);
      expect(sink.events.length, 2);
    });

    test('bei Nein verworfen und nichts mehr gesendet', () {
      final sink = MockAnalytics();
      bool? consent;
      final a = ConsentedAnalytics(sink, () => consent, 1);
      a.capture(AnalyticsEvent.appOpened);
      consent = false;
      a.decided(allowed: false);
      a.capture(AnalyticsEvent.videoLiked);
      a.identify('p1');
      expect(sink.events, isEmpty);
      expect(sink.accountId, isNull);
    });

    test('Puffer ist begrenzt', () {
      final sink = MockAnalytics();
      bool? consent;
      final a = ConsentedAnalytics(sink, () => consent, 1);
      for (var i = 0; i < 50; i++) {
        a.capture(AnalyticsEvent.videoLiked);
      }
      consent = true;
      a.decided(allowed: true);
      expect(sink.events.length, ConsentedAnalytics.maxBuffered);
    });
  });

  test('Sentry: Nutzer, Anfrage und Klick-Spuren werden entfernt', () {
    final event = SentryEvent(
      user: SentryUser(id: 'u1', email: 'anna@example.com'),
      breadcrumbs: [
        Breadcrumb(category: 'ui.click', message: 'Anna'),
        Breadcrumb(category: 'navigation', message: '/feed'),
      ],
    );
    final scrubbed = scrubEvent(event, Hint())!;
    expect(scrubbed.user, isNull);
    expect(scrubbed.breadcrumbs!.map((b) => b.category), ['navigation']);
  });

  test('Moderationshinweis aus JSON', () {
    final n = ModerationNotice.fromJson({
      'id': 'a1',
      'target_type': 'comment',
      'action': 'delete',
      'reason': 'Beleidigung',
      'preview': null,
      'created_at': '2026-12-09T10:00:00Z',
      'can_appeal': true,
      'appeal_status': 'reverted',
    });
    expect(n.action, ModerationActionKind.delete);
    expect(n.appealStatus, AppealStatus.reverted);
    final b = DeletionBlocker.fromJson({
      'group_id': 'g1',
      'title': null,
      'reason': 'payout_pending',
      'collected_cents': 100,
      'currency': 'EUR',
    });
    expect(b.reason, BlockReason.payoutPending);
  });
}
