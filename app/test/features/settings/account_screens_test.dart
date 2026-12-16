import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlo/core/analytics/analytics.dart';
import 'package:wishlo/features/settings/domain/account.dart';

import '../../support/account_fakes.dart';
import '../../support/fakes.dart';

Future<void> openSettings(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('nav-profile')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('open-settings')));
  await tester.pumpAndSettle();
}

Future<void> openDelete(WidgetTester tester) async {
  await openSettings(tester);
  await tester.scrollUntilVisible(
    find.byKey(const Key('open-delete-account')),
    200,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.ensureVisible(find.byKey(const Key('open-delete-account')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('open-delete-account')));
  await tester.pumpAndSettle();
}

ModerationNotice notice({bool canAppeal = true, AppealStatus? status}) =>
    ModerationNotice(
      id: 'a1',
      targetType: 'video',
      action: ModerationActionKind.hide,
      reason: 'Werbung ohne Kennzeichnung',
      preview: 'Mein Lieblingsspiel',
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
      canAppeal: canAppeal,
      appealStatus: status,
      appealNote: status == AppealStatus.upheld ? 'Bleibt so.' : null,
    );

void main() {
  group('Einstellungen', () {
    testWidgets('Datenexport öffnet das Teilen-Menü mit der Datei', (
      tester,
    ) async {
      final exporter = FakeExportSharer();
      await pumpWishlo(tester, exporter: exporter);
      await openSettings(tester);
      await tester.tap(find.byKey(const Key('export-data')));
      await tester.pumpAndSettle();
      expect(exporter.shared.single.$1, contains('wishlo-export-1'));
      expect(exporter.shared.single.$2, 'Meine Wishlo-Daten');
    });

    testWidgets('Analyse lässt sich ein- und ausschalten', (tester) async {
      final analytics = MockAnalytics();
      await pumpWishlo(tester, analytics: analytics);
      await openSettings(tester);
      final toggle = find.byKey(const Key('analytics-consent'));
      expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
      expect(consentSyncCalls, [
        false,
      ], reason: 'Stand beim Start an den Server');
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
      expect(consentSyncCalls, [false, true], reason: 'Änderung an den Server');
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(consentSyncCalls, [
        false,
        true,
        false,
      ], reason: 'Widerruf an den Server');
    });

    testWidgets('Meine Meldungen: Eingang, Stand und Entscheidung', (
      tester,
    ) async {
      final now = DateTime.now();
      await pumpWishlo(
        tester,
        account: FakeAccountRepository(
          reports: [
            MyReport(
              id: 'r1',
              targetType: 'video',
              reason: 'misleading',
              details: 'Preis stimmt nicht',
              targetText: 'Siebträger',
              state: ReportState.inReview,
              createdAt: now.subtract(const Duration(hours: 3)),
            ),
            MyReport(
              id: 'r2',
              targetType: 'comment',
              reason: 'spam',
              state: ReportState.rejected,
              createdAt: now.subtract(const Duration(days: 2)),
              handledAt: now.subtract(const Duration(days: 1)),
            ),
          ],
        ),
      );
      await openSettings(tester);
      final open = find.byKey(const Key('open-my-reports'));
      // Liste ist länger als der Bildschirm (Creator-Bereich oben)
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(
        find.text('Video · Preis, Link oder Produkt stimmt nicht'),
        findsOneWidget,
      );
      expect(
        find.text('Deine Beschreibung: „Preis stimmt nicht“'),
        findsOneWidget,
      );
      expect(
        find.text('In Prüfung – der Inhalt ist bis dahin offline'),
        findsOneWidget,
      );
      expect(find.text('Kommentar · Spam oder Betrug'), findsOneWidget);
      expect(
        find.text('Entschieden: kein Verstoß festgestellt'),
        findsOneWidget,
      );
      expect(find.textContaining('Entschieden vor'), findsOneWidget);
    });
  });

  group('Einwilligung zur Analyse', () {
    testWidgets('wird einmal gefragt; Ja sendet gepufferte Ereignisse', (
      tester,
    ) async {
      final analytics = MockAnalytics();
      await pumpWishlo(tester, analytics: analytics, askConsent: true);
      expect(find.byKey(const Key('analytics-consent-dialog')), findsOneWidget);
      expect(analytics.events, isEmpty);
      await tester.tap(find.byKey(const Key('analytics-consent-yes')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('analytics-consent-dialog')), findsNothing);
      expect(
        analytics.events.map((e) => e.$1),
        contains(AnalyticsEvent.appOpened),
      );
      expect(analytics.accountId, 'p-anna');
      expect(analytics.events.first.$2['session_number'], 1);
      expect(consentSyncCalls, [true]);
    });

    testWidgets('Nein: nichts wird gesendet', (tester) async {
      final analytics = MockAnalytics();
      await pumpWishlo(tester, analytics: analytics, askConsent: true);
      await tester.tap(find.byKey(const Key('analytics-consent-no')));
      await tester.pumpAndSettle();
      expect(analytics.events, isEmpty);
      expect(analytics.accountId, isNull);
    });

    testWidgets('schon beantwortet: kein Dialog', (tester) async {
      await pumpWishlo(tester);
      expect(find.byKey(const Key('analytics-consent-dialog')), findsNothing);
    });
  });

  group('Konto löschen', () {
    testWidgets('erst nach Bestätigungswort, danach zurück zum Login', (
      tester,
    ) async {
      final account = FakeAccountRepository();
      await pumpWishlo(tester, account: account);
      await openDelete(tester);
      expect(find.byKey(const Key('delete-info')), findsOneWidget);
      expect(find.textContaining('zweites Elternteil'), findsOneWidget);

      final button = find.byKey(const Key('delete-account'));
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      await tester.enterText(
        find.byKey(const Key('delete-confirm')),
        'löschen',
      );
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(button).onPressed, isNotNull);

      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(account.deleted, isTrue);
      expect(find.text('Willkommen bei Wishlo'), findsOneWidget);
    });

    testWidgets('Gruppen mit Geld blockieren mit Erklärung', (tester) async {
      final account = FakeAccountRepository(
        blockers: [
          const DeletionBlocker(
            groupId: 'g1',
            title: 'Espressomaschine für Carla',
            reason: BlockReason.money,
            collectedCents: 6621,
            currency: 'EUR',
          ),
        ],
      );
      await pumpWishlo(tester, account: account);
      await openDelete(tester);
      expect(find.byKey(const Key('delete-blocked')), findsOneWidget);
      expect(find.text('Espressomaschine für Carla'), findsOneWidget);
      expect(find.textContaining('66,21'), findsOneWidget);
      expect(find.textContaining('Übertrage die Organisation'), findsOneWidget);
      expect(find.byKey(const Key('delete-account')), findsNothing);
    });

    testWidgets('alte Anmeldung: Code bestätigen, dann gelöscht', (
      tester,
    ) async {
      final auth = FakeAuthRepository(signedIn: true);
      final account = FakeAccountRepository(needsReauth: true);
      await pumpWishlo(tester, auth: auth, account: account);
      await openDelete(tester);
      await tester.enterText(
        find.byKey(const Key('delete-confirm')),
        'LÖSCHEN',
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('delete-account')));
      await tester.tap(find.byKey(const Key('delete-account')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('delete-reauth')), findsOneWidget);
      expect(find.textContaining('anna@example.com'), findsOneWidget);
      await tester.tap(find.byKey(const Key('reauth-send-code')));
      await tester.pumpAndSettle();
      expect(auth.lastCodeSentTo, 'anna@example.com');
      await tester.enterText(
        find.byKey(const Key('reauth-code')),
        FakeAuthRepository.validCode,
      );
      await tester.tap(find.byKey(const Key('reauth-confirm')));
      await tester.pumpAndSettle();
      expect(account.deleteCalls, 2);
      expect(account.deleted, isTrue);
      expect(find.text('Willkommen bei Wishlo'), findsOneWidget);
    });
  });

  group('Hinweise der Moderation', () {
    Future<void> openModeration(WidgetTester tester) async {
      await openSettings(tester);
      await tester.tap(find.byKey(const Key('open-moderation')));
      await tester.pumpAndSettle();
    }

    testWidgets('leer', (tester) async {
      await pumpWishlo(tester);
      await openModeration(tester);
      expect(find.text('Keine Hinweise – alles in Ordnung.'), findsOneWidget);
    });

    testWidgets('Begründung sehen und Widerspruch einlegen', (tester) async {
      final account = FakeAccountRepository(notices: [notice()]);
      await pumpWishlo(tester, account: account);
      await openModeration(tester);
      expect(find.text('Video · Ausgeblendet'), findsOneWidget);
      expect(
        find.text('Begründung: Werbung ohne Kennzeichnung'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('appeal-a1')));
      await tester.pumpAndSettle();
      final send = find.byKey(const Key('appeal-send'));
      expect(tester.widget<FilledButton>(send).onPressed, isNull);
      await tester.enterText(
        find.byKey(const Key('appeal-text')),
        'Das Video ist als Werbung markiert.',
      );
      await tester.pumpAndSettle();
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(account.appeals['a1'], 'Das Video ist als Werbung markiert.');
      expect(find.text('Widerspruch wird geprüft'), findsOneWidget);
      expect(find.byKey(const Key('appeal-a1')), findsNothing);
    });

    testWidgets('Ergebnis und abgelaufene Frist', (tester) async {
      final account = FakeAccountRepository(
        notices: [notice(canAppeal: false, status: AppealStatus.upheld)],
      );
      await pumpWishlo(tester, account: account, locale: const Locale('en'));
      await openModeration(tester);
      expect(
        find.text('Appeal rejected – the decision stands'),
        findsOneWidget,
      );
      expect(find.text('Reply: Bleibt so.'), findsOneWidget);
      expect(find.byKey(const Key('appeal-a1')), findsNothing);
    });
  });
}
