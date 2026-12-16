import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlo/features/creator/domain/creator_status.dart';

import '../../support/creator_fakes.dart';
import '../../support/fakes.dart';

/// Scrollt im Formular (ListView baut erst beim Scrollen), bis [key] sichtbar ist.
Future<void> reveal(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

/// Creator-Bereich liegt hinter dem Zahnrad im Profil.
Future<void> openProfile(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('nav-profile')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('open-settings')));
  await tester.pumpAndSettle();
}

void main() {
  group('Eingaben', () {
    test('Instagram-/TikTok-Link wird wie im Backend geprüft', () {
      expect(
        normalizeSocialUrl(' instagram.com/anna '),
        'https://instagram.com/anna',
      );
      expect(
        normalizeSocialUrl('http://www.tiktok.com/@anna'),
        'https://www.tiktok.com/@anna',
      );
      expect(normalizeSocialUrl('https://m.instagram.com/anna'), isNotNull);
      expect(normalizeSocialUrl('https://youtube.com/@anna'), isNull);
      expect(normalizeSocialUrl('https://instagram.com.evil.de/x'), isNull);
      expect(normalizeSocialUrl('instagram.com/'), isNull);
      expect(normalizeSocialUrl(''), isNull);
    });

    test('Followerzahl mit Tausenderpunkt', () {
      expect(parseFollowerCount('12.400'), 12400);
      expect(parseFollowerCount('12 400'), 12400);
      expect(parseFollowerCount('0'), 0);
      expect(parseFollowerCount('-3'), isNull);
      expect(parseFollowerCount('viele'), isNull);
      expect(parseFollowerCount(''), isNull);
    });
  });

  testWidgets('Ohne Creator-Status: kein ＋ im Feed, Bewerbung absenden', (
    tester,
  ) async {
    final creator = FakeCreatorRepository(status: CreatorStatus.none);
    await pumpWishlo(tester, creator: creator);

    expect(find.byKey(const Key('feed-upload')), findsNothing);
    await openProfile(tester);
    expect(find.byKey(const Key('creator-card')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('creator-apply')));
    await tester.tap(find.byKey(const Key('creator-apply')));
    await tester.pumpAndSettle();

    // Leeres Formular: Fehler an jedem Feld und bei der Zustimmung
    await reveal(tester, 'creator-submit');
    await tester.tap(find.byKey(const Key('creator-submit')));
    await tester.pumpAndSettle();
    expect(
      find.text('Bitte 2 bis 50 Zeichen.', skipOffstage: false),
      findsOneWidget,
    );
    expect(
      find.text(
        'Bitte einen Link zu deinem Instagram- oder TikTok-Profil.',
        skipOffstage: false,
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('creator-consent-error')), findsOneWidget);
    expect(creator.applications, isEmpty);

    await tester.enterText(find.byKey(const Key('creator-name')), 'Annas Ecke');
    await tester.enterText(
      find.byKey(const Key('creator-social')),
      'youtube.com/anna',
    );
    await tester.enterText(find.byKey(const Key('creator-followers')), '1.200');
    await tester.enterText(
      find.byKey(const Key('creator-description')),
      'Geschenkideen für Bücherfans',
    );
    await reveal(tester, 'creator-submit');
    await tester.tap(find.byKey(const Key('creator-submit')));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Bitte einen Link zu deinem Instagram- oder TikTok-Profil.',
        skipOffstage: false,
      ),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const Key('creator-social')),
      'instagram.com/annas.ecke',
    );
    // Richtlinien lesen öffnet den Text
    await tester.ensureVisible(
      find.byKey(const Key('creator-read-guidelines')),
    );
    await tester.tap(find.byKey(const Key('creator-read-guidelines')));
    await tester.pumpAndSettle();
    expect(find.text('Creator-Richtlinien'), findsOneWidget);
    Navigator.of(tester.element(find.text('Creator-Richtlinien'))).pop();
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('creator-accept-guidelines')),
        matching: find.byType(Checkbox),
      ),
    );
    await reveal(tester, 'creator-accept-terms');
    await tester.tap(find.byKey(const Key('creator-accept-terms')));
    await reveal(tester, 'creator-submit');
    await tester.tap(find.byKey(const Key('creator-submit')));
    await tester.pumpAndSettle();

    expect(creator.applications, hasLength(1));
    final sent = creator.applications.single;
    expect(sent.socialUrl, 'https://instagram.com/annas.ecke');
    expect(sent.followerCount, 1200);
    expect(sent.acceptGuidelines && sent.acceptTerms, isTrue);

    // Zurück im Profil: Status „wird geprüft“, weiterhin kein Upload
    expect(
      find.text('Danke! Deine Bewerbung ist eingegangen.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('creator-pending')), findsOneWidget);
    expect(find.byKey(const Key('creator-apply')), findsNothing);
    expect(find.byKey(const Key('feed-upload')), findsNothing);
  });

  testWidgets('Abgelehnt: Grund sichtbar, erneut bewerben möglich', (
    tester,
  ) async {
    await pumpWishlo(
      tester,
      creator: FakeCreatorRepository(
        status: const CreatorStatus(
          state: CreatorApplicationState.rejected,
          displayName: 'Annas Ecke',
          rejectReason: 'Bitte mehr eigene Inhalte zeigen',
        ),
      ),
    );
    await openProfile(tester);
    expect(find.byKey(const Key('creator-rejected')), findsOneWidget);
    expect(
      find.text('Grund: Bitte mehr eigene Inhalte zeigen'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.byKey(const Key('creator-apply-again')));
    await tester.tap(find.byKey(const Key('creator-apply-again')));
    await tester.pumpAndSettle();
    // Anzeigename ist vorausgefüllt
    expect(find.text('Annas Ecke'), findsOneWidget);
  });

  testWidgets('Angenommen: ＋ im Feed und Provisionsanteil', (tester) async {
    await pumpWishlo(tester, creator: FakeCreatorRepository());
    expect(find.byKey(const Key('feed-upload')), findsOneWidget);
    await openProfile(tester);
    expect(find.byKey(const Key('creator-accepted')), findsOneWidget);
    expect(find.text('Wishlo-Creator'), findsOneWidget);
    expect(find.text('Dein Provisionsanteil: 70 %'), findsOneWidget);
  });

  testWidgets('Wishlo-Team: Upload ohne Bewerbung', (tester) async {
    await pumpWishlo(
      tester,
      creator: FakeCreatorRepository(
        status: const CreatorStatus(
          state: CreatorApplicationState.none,
          isAdmin: true,
          canUpload: true,
        ),
      ),
    );
    expect(find.byKey(const Key('feed-upload')), findsOneWidget);
    await openProfile(tester);
    expect(find.byKey(const Key('creator-admin')), findsOneWidget);
    expect(find.byKey(const Key('creator-apply')), findsNothing);
  });

  testWidgets('Untere Leiste: vier Ziele, Upload steckt im Feed', (
    tester,
  ) async {
    await pumpWishlo(
      tester,
      creator: FakeCreatorRepository(status: CreatorStatus.none),
    );
    await tester.tap(find.byKey(const Key('nav-groups')));
    await tester.pumpAndSettle();
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.destinations, hasLength(4));
    expect(bar.selectedIndex, 2);
  });
}
