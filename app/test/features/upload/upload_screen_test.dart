import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlo/core/errors/app_failure.dart';
import 'package:wishlo/features/profile/domain/profile.dart';
import 'package:wishlo/features/feed/domain/feed_item.dart';
import 'package:wishlo/features/upload/domain/my_video.dart';
import 'package:wishlo/features/upload/domain/shop_link.dart';

import 'package:wishlo/features/upload/presentation/upload_screen.dart';

import '../../support/fakes.dart';
import '../../support/feed_fakes.dart';
import '../../support/upload_fakes.dart';

/// ＋ oben links in Entdecken (nicht mehr in der unteren Leiste).
Future<void> openUpload(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('feed-upload')));
  await tester.pumpAndSettle();
}

Future<void> next(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('upload-next')));
  await tester.pumpAndSettle();
}

/// Scrollt im aktuellen Schritt, bis das Element gebaut und sichtbar ist.
Future<void> reveal(WidgetTester tester, Key key) async {
  await tester.scrollUntilVisible(
    find.byKey(key),
    150,
    scrollable: find
        .descendant(
          of: find.byType(UploadScreen),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
}

Future<void> tapVisible(WidgetTester tester, Key key) async {
  await reveal(tester, key);
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

Future<void> enter(WidgetTester tester, Key key, String text) async {
  await reveal(tester, key);
  await tester.enterText(find.byKey(key), text);
  await tester.pump();
}

FilledButton nextButton(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byKey(const Key('upload-next')));

void main() {
  testWidgets('Ganzer Ablauf: Galerie, Schnitt, Links, Details, wartet', (
    tester,
  ) async {
    final uploads = FakeUploadRepository();
    final picker = FakeMediaPicker();
    final videos = FakeVideoFactory();
    await pumpWishlo(tester, uploads: uploads, picker: picker, videos: videos);
    await openUpload(tester);

    expect(find.text('Schritt 1 von 5 · Video oder Fotos'), findsOneWidget);
    expect(nextButton(tester).onPressed, isNull);
    await tester.tap(find.byKey(const Key('upload-gallery')));
    await tester.pumpAndSettle();
    expect(find.text('0:45 · Hochformat'), findsOneWidget);
    await next(tester);

    // Schnitt: Vorschau aus der lokalen Datei, Text-Overlay erscheint darüber
    expect(videos.created.last.url, Uri.file(portraitVideo.path));
    expect(find.text('Länge 0:45'), findsOneWidget);
    await enter(tester, const Key('upload-overlay'), 'Perfekt für Kaffeefans');
    await tester.pump();
    expect(find.byKey(const Key('video-overlay-text')), findsOneWidget);
    await enter(tester, const Key('upload-caption'), 'Mein Lieblingsgeschenk');
    await next(tester);

    // Videoart und Links: Preis kommt aus der Prüfung, nicht aus der App
    expect(nextButton(tester).onPressed, isNull);
    await tapVisible(tester, const Key('kind-wishlo'));
    await enter(tester, const Key('link-0'), shopLink);
    await tapVisible(tester, const Key('link-add'));
    await enter(tester, const Key('link-1'), brokenLink);
    await tapVisible(tester, const Key('links-check'));
    expect(
      find.text('Kabellose Kopfhörer · 79,99 € bei shop.example'),
      findsOneWidget,
    );
    expect(find.textContaining('nicht gelesen werden'), findsOneWidget);
    expect(nextButton(tester).onPressed, isNotNull);
    await next(tester);

    // Details: Kategorie wählen, keine Preisspanne und keine Werbe-Frage mehr
    expect(find.byKey(const Key('ad-no')), findsNothing);
    expect(nextButton(tester).onPressed, isNull);
    await tapVisible(tester, const Key('upload-category'));
    await tester.tap(find.text('Technik').last);
    await tester.pumpAndSettle();
    await tapVisible(tester, const Key('occasion-birthday'));
    await enter(tester, const Key('upload-tags'), '#Kaffee küche');
    await tester.pump();
    await next(tester);

    expect(find.text('Alles bereit'), findsOneWidget);
    expect(find.byKey(const Key('summary-link-1')), findsOneWidget);
    await tapVisible(tester, const Key('upload-publish'));
    expect(find.textContaining('wartet auf Prüfung'), findsOneWidget);

    final req = uploads.started.single;
    expect(req['kind'], 'wishlo');
    expect(req['links'], [shopLink, brokenLink]);
    expect(req.containsKey('priceRange'), isFalse);
    expect(req['overlayText'], 'Perfekt für Kaffeefans');
    expect(req['categorySlug'], 'tech');
    expect(req['occasions'], ['birthday']);
    expect(req['tags'], ['kaffee', 'küche']);

    await tester.tap(find.byKey(const Key('upload-to-my-videos')));
    await tester.pumpAndSettle();
    expect(find.text('Meine Videos'), findsWidgets);
    expect(find.text('Mein Lieblingsgeschenk'), findsOneWidget);
    expect(find.text('Wartet auf Prüfung'), findsOneWidget);
  });

  testWidgets('Querformat wird abgelehnt', (tester) async {
    await pumpWishlo(tester, picker: FakeMediaPicker(landscapeVideo));
    await openUpload(tester);
    await tester.tap(find.byKey(const Key('upload-record')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Querformat'), findsOneWidget);
    expect(nextButton(tester).onPressed, isNull);
  });

  testWidgets(
    'Kinderprofil kann nicht hochladen und wechselt zum eigenen Profil',
    (tester) async {
      final child = childProfile();
      await pumpWishlo(
        tester,
        profiles: FakeProfileRepository(
          MyProfiles(main: mainProfile(), children: [child]),
        ),
        prefs: {'flutter.active_profile_id': child.id},
      );
      // Im Kinderprofil gibt es kein ＋; direkt aufgerufen bleibt es gesperrt
      expect(find.byKey(const Key('feed-upload')), findsNothing);
      GoRouter.of(tester.element(find.byType(Scaffold).first)).push('/upload');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('upload-kids-blocked')), findsOneWidget);
      expect(find.byKey(const Key('upload-gallery')), findsNothing);

      await tester.tap(find.byKey(const Key('upload-switch-main')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('upload-gallery')), findsOneWidget);
    },
  );

  testWidgets('Gesponsert: Marke Pflicht, Link unverändert, Werbung', (
    tester,
  ) async {
    final uploads = FakeUploadRepository();
    await pumpWishlo(tester, uploads: uploads);
    await openUpload(tester);
    await tester.tap(find.byKey(const Key('upload-gallery')));
    await tester.pumpAndSettle();
    await next(tester);
    await next(tester);

    await tapVisible(tester, const Key('kind-sponsored'));
    expect(find.byKey(const Key('link-add')), findsNothing);
    await enter(tester, const Key('link-0'), brandLink);
    await enter(tester, const Key('upload-discount-code'), 'EVA10');
    await tapVisible(tester, const Key('links-check'));
    expect(find.text('Erkannt: Klangwerk Kopfhörer'), findsOneWidget);
    expect(find.textContaining('79,99'), findsNothing, reason: 'kein Preis');
    expect(nextButton(tester).onPressed, isNull, reason: 'Marke fehlt');
    await enter(tester, const Key('upload-brand'), 'Klangwerk');
    await tester.pumpAndSettle();
    expect(nextButton(tester).onPressed, isNotNull);

    // Geänderter Link muss neu geprüft werden
    await enter(tester, const Key('link-0'), '$brandLink&x=1');
    await tester.pumpAndSettle();
    expect(nextButton(tester).onPressed, isNull);
    await enter(tester, const Key('link-0'), brandLink);
    await tester.pumpAndSettle();
    await next(tester);
    await tapVisible(tester, const Key('upload-category'));
    await tester.tap(find.text('Technik').last);
    await tester.pumpAndSettle();
    await next(tester);
    expect(find.text('Gesponsert · Klangwerk'), findsOneWidget);
    expect(find.text('Rabattcode: EVA10'), findsOneWidget);
    expect(find.text('Werbung'), findsOneWidget);
    await tapVisible(tester, const Key('upload-publish'));
    final req = uploads.started.single;
    expect(
      [req['kind'], req['links'], req['brand'], req['discountCode']],
      [
        'sponsored',
        [brandLink],
        'Klangwerk',
        'EVA10',
      ],
    );
  });

  testWidgets(
    'Nicht lesbare Links: Hinweis sofort, ohne lesbaren Link kein Weiter',
    (tester) async {
      final uploads = FakeUploadRepository();
      await pumpWishlo(tester, uploads: uploads);
      await openUpload(tester);
      await tester.tap(find.byKey(const Key('upload-gallery')));
      await tester.pumpAndSettle();
      await next(tester);
      await next(tester);
      await tapVisible(tester, const Key('kind-wishlo'));
      await enter(tester, const Key('link-0'), 'kein link');
      await tapVisible(tester, const Key('links-check'));
      expect(
        find.text('Bitte gib einen vollständigen Link ein (https://…).'),
        findsOneWidget,
      );
      expect(uploads.checked, isEmpty, reason: 'App prüft die Form selbst');
      await enter(tester, const Key('link-0'), brokenLink);
      await tapVisible(tester, const Key('links-check'));
      await reveal(tester, const Key('links-none-readable'));
      expect(find.byKey(const Key('links-none-readable')), findsOneWidget);
      expect(nextButton(tester).onPressed, isNull);

      uploads.failCheck = const AppFailure.notAllowed();
      await enter(tester, const Key('link-0'), shopLink);
      await tapVisible(tester, const Key('links-check'));
      await reveal(tester, const Key('links-check-error'));
      expect(find.byKey(const Key('links-check-error')), findsOneWidget);
    },
  );

  testWidgets('Fehler beim Veröffentlichen: Meldung und erneuter Versuch', (
    tester,
  ) async {
    final uploads = FakeUploadRepository()
      ..failStart = const AppFailure.rateLimited();
    await pumpWishlo(tester, uploads: uploads);
    await openUpload(tester);
    await tester.tap(find.byKey(const Key('upload-gallery')));
    await tester.pumpAndSettle();
    await next(tester);
    await next(tester);
    await tapVisible(tester, const Key('kind-wishlo'));
    await enter(tester, const Key('link-0'), shopLink);
    await tapVisible(tester, const Key('links-check'));
    await next(tester);
    await tapVisible(tester, const Key('upload-category'));
    await tester.tap(find.text('Technik').last);
    await tester.pumpAndSettle();
    await next(tester);
    expect(find.text('Werbung'), findsNothing);

    await tapVisible(tester, const Key('upload-publish'));
    expect(find.byKey(const Key('upload-error')), findsOneWidget);
    expect(find.text('Erneut versuchen'), findsOneWidget);

    uploads
      ..failStart = null
      ..mockStatus = VideoStatus.live;
    await tapVisible(tester, const Key('upload-publish'));
    expect(
      find.text('Dein Video ist live!'),
      findsOneWidget,
      reason: 'Videos des Wishlo-Teams gehen direkt live',
    );

    // Zurück-Taste (System) auf dem Ergebnis verlässt den Ablauf nicht kaputt
    await tester.tap(find.byKey(const Key('upload-another')));
    await tester.pumpAndSettle();
    expect(find.text('Schritt 1 von 5 · Video oder Fotos'), findsOneWidget);
  });

  testWidgets('Meine Videos: Status, Begründung, löschen', (tester) async {
    final uploads = FakeUploadRepository(
      videos: [
        MyVideo(
          id: 'v1',
          status: VideoStatus.review,
          createdAt: DateTime.now(),
          productTitle: 'Rucksack',
          moderationReason: 'not_portrait',
        ),
        MyVideo(
          id: 'v2',
          status: VideoStatus.removed,
          createdAt: DateTime.now(),
          productTitle: 'Messer',
          moderationReason: 'weapons',
        ),
        MyVideo(
          id: 'v3',
          status: VideoStatus.live,
          createdAt: DateTime.now(),
          productTitle: 'Kamera',
          kind: VideoKind.sponsored,
        ),
        MyVideo(
          id: 'v4',
          status: VideoStatus.removed,
          createdAt: DateTime.now(),
          productTitle: 'Lampe',
          reviewReason: 'link_mismatch',
        ),
      ],
    );
    await pumpWishlo(tester, uploads: uploads);
    await tester.tap(find.byIcon(Icons.card_giftcard_outlined));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('tab-my-videos')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tab-my-videos')));
    await tester.pumpAndSettle();

    expect(find.text('Wartet auf Prüfung'), findsOneWidget);
    expect(find.text('Das Video ist nicht im Hochformat.'), findsOneWidget);
    expect(find.text('Entfernt'), findsNWidgets(2));
    expect(
      find.text('Abgelehnt: Der Link passt nicht zum Produkt im Video.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('my-video-ad-v3')), findsOneWidget);
    expect(find.textContaining('verstößt gegen unsere Regeln'), findsOneWidget);
    expect(find.byKey(const Key('my-video-reason-v3')), findsNothing);

    await tester.tap(find.byKey(const Key('delete-video-v1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-delete-video')));
    await tester.pumpAndSettle();
    expect(uploads.deleted, ['v1']);
    expect(find.text('Rucksack'), findsNothing);
    expect(find.text('Video gelöscht'), findsOneWidget);
  });

  testWidgets('Feed zeigt den Text-Overlay', (tester) async {
    await pumpWishlo(
      tester,
      feed: FakeFeedRepository(
        forYou: [feedItem('v1', overlayText: 'Für Kaffeefans')],
      ),
    );
    expect(find.text('Für Kaffeefans'), findsOneWidget);
    expect(find.byKey(const Key('video-overlay-text')), findsOneWidget);
  });

  testWidgets('Foto-Beitrag im Feed: seitlich durchwischen', (tester) async {
    await pumpWishlo(
      tester,
      feed: FakeFeedRepository(
        forYou: [
          FeedItem(
            videoId: 'p1',
            images: const ['demo-photo:home:0', 'demo-photo:home:1'],
            creator: const FeedCreator(profileId: 'p-x', name: 'Eva'),
            productId: 'prod-1',
            productTitle: 'Kräutergarten',
          ),
        ],
      ),
    );
    expect(find.text('1/2'), findsOneWidget);
    await tester.drag(
      find.byKey(const Key('post-carousel')),
      const Offset(-300, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('2/2'), findsOneWidget);
  });
}
