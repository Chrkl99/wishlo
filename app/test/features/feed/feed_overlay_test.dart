import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlo/features/feed/domain/feed_item.dart';
import 'package:wishlo/features/feed/domain/price_band.dart';
import 'package:wishlo/features/prices/domain/video_price.dart';
import 'package:wishlo/features/upload/domain/shop_link.dart';

import '../../support/fakes.dart';
import '../../support/feed_fakes.dart';
import '../../support/prices_fakes.dart';

FeedItem sponsored(String id) => feedItem(
  id,
  title: 'Waffeleisen Herz',
  price: null,
  isAd: true,
  kind: VideoKind.sponsored,
  brand: 'Herzeisen',
  discountCode: 'WAFFEL15',
);

Finder card(String id, Finder f) =>
    find.descendant(of: find.byKey(Key('product-card-$id')), matching: f);

void main() {
  group('Wishlo-Video', () {
    testWidgets(
      'zeigt ab-Preis mit Shop, Stand, Hinweis – nie „am günstigsten“',
      (tester) async {
        await pumpWishlo(
          tester,
          feed: FakeFeedRepository(
            forYou: [feedItem('v1', title: 'Siebträger')],
          ),
        );
        expect(
          card(
            'v1',
            find.textContaining(RegExp(r'^ab 129,94.€ bei Shop Süd$')),
          ),
          findsOneWidget,
        );
        expect(
          card('v1', find.text('Stand: heute · zzgl. Versand')),
          findsOneWidget,
        );
        expect(card('v1', find.text('Zum Shop')), findsOneWidget);
        expect(card('v1', find.text('Weitere Shops')), findsOneWidget);
        expect(
          card('v1', find.text('Anzeige · Provisionslink')),
          findsOneWidget,
        );
        expect(card('v1', find.text("Ich hab's gekauft")), findsOneWidget);
        expect(find.textContaining('günstigst'), findsNothing);
        // Kein Rabattcode, kein „Werbung“ bei Wishlo-Videos
        expect(find.byKey(const Key('copy-code-v1')), findsNothing);
        expect(find.byKey(const Key('sponsored-label-v1')), findsNothing);
      },
    );

    testWidgets('Preis von gestern: Stand mit Datum', (tester) async {
      final old = DateTime.now().subtract(const Duration(days: 1));
      await pumpWishlo(
        tester,
        feed: FakeFeedRepository(forYou: [feedItem('v1', fetchedAt: old)]),
      );
      expect(
        find.text('Stand: ${old.day}.${old.month}.${old.year} · zzgl. Versand'),
        findsOneWidget,
      );
    });

    testWidgets('ohne aktuellen Preis: kein Preis, kein Stand', (tester) async {
      await pumpWishlo(
        tester,
        feed: FakeFeedRepository(forYou: [feedItem('v1', price: null)]),
      );
      expect(card('v1', find.text('Preis im Shop')), findsOneWidget);
      expect(find.byKey(const Key('price-stand-v1')), findsNothing);
      expect(card('v1', find.text('Zum Shop')), findsOneWidget);
    });

    testWidgets('„Zum Shop“ zählt den Klick und öffnet im In-App-Browser', (
      tester,
    ) async {
      final prices = FakePricesRepository(
        shopUrls: {'v1': 'https://shop.example/espresso'},
      );
      final links = FakeLinkOpener();
      await pumpWishlo(
        tester,
        feed: FakeFeedRepository(forYou: [feedItem('v1')]),
        prices: prices,
        links: links,
      );
      await tester.tap(find.byKey(const Key('to-shop-v1')));
      await tester.pumpAndSettle();
      expect(prices.shopOpens, [('v1', null)]);
      expect(links.uris.single.toString(), 'https://shop.example/espresso');
    });

    testWidgets('„Weitere Shops“: alle Links mit Preisen, wählbar', (
      tester,
    ) async {
      final prices = FakePricesRepository(
        byVideo: {
          'v1': [
            videoPrice('l-nord', 'Shop Nord', position: 1, price: 12999),
            videoPrice('l-sued', 'Shop Süd', position: 2, price: 12499),
            videoPrice('l-west', 'Shop West', position: 3, available: false),
          ],
        },
        shopUrls: {'v1/l-nord': 'https://nord.example/x'},
      );
      final links = FakeLinkOpener();
      await pumpWishlo(
        tester,
        feed: FakeFeedRepository(forYou: [feedItem('v1')]),
        prices: prices,
        links: links,
      );
      await tester.tap(find.byKey(const Key('more-shops-v1')));
      await tester.pumpAndSettle();

      final sued = tester.getTopLeft(find.byKey(const Key('shop-l-sued')));
      final nord = tester.getTopLeft(find.byKey(const Key('shop-l-nord')));
      final west = tester.getTopLeft(find.byKey(const Key('shop-l-west')));
      expect(sued.dy, lessThan(nord.dy));
      expect(nord.dy, lessThan(west.dy));
      expect(
        find.descendant(
          of: find.byKey(const Key('shop-l-west')),
          matching: find.text('Preis im Shop'),
        ),
        findsOneWidget,
      );
      expect(find.text('Gerade nicht lieferbar'), findsOneWidget);
      expect(find.textContaining('günstigst'), findsNothing);
      expect(find.byKey(const Key('shops-affiliate-hint')), findsOneWidget);

      await tester.tap(find.byKey(const Key('shop-l-nord')));
      await tester.pumpAndSettle();
      expect(prices.shopOpens, [('v1', 'l-nord')]);
      expect(links.uris.single.toString(), 'https://nord.example/x');
    });

    testWidgets('Link kaputt: Hinweis statt Absturz', (tester) async {
      final links = FakeLinkOpener()..result = false;
      await pumpWishlo(
        tester,
        feed: FakeFeedRepository(forYou: [feedItem('v1')]),
        prices: FakePricesRepository(shopUrls: {'v1': 'https://x.example'}),
        links: links,
      );
      await tester.tap(find.byKey(const Key('to-shop-v1')));
      await tester.pump();
      expect(
        find.text('Der Link konnte nicht geöffnet werden.'),
        findsOneWidget,
      );
    });
  });

  group('Gesponsertes Video', () {
    testWidgets('Werbung, Marke, Rabattcode – kein Preisvergleich', (
      tester,
    ) async {
      await pumpWishlo(
        tester,
        feed: FakeFeedRepository(forYou: [sponsored('v1')]),
      );
      expect(card('v1', find.text('Werbung')), findsOneWidget);
      expect(card('v1', find.text('Herzeisen')), findsOneWidget);
      expect(card('v1', find.text('WAFFEL15')), findsOneWidget);
      expect(card('v1', find.text('Zum Shop')), findsOneWidget);
      expect(find.byKey(const Key('more-shops-v1')), findsNothing);
      expect(find.byKey(const Key('price-line-v1')), findsNothing);
      expect(find.text('Anzeige · Provisionslink'), findsNothing);
      // „Werbung“ nur einmal (nicht zusätzlich neben dem Creator)
      expect(find.byKey(const Key('ad-label')), findsNothing);
    });

    testWidgets('Kopieren legt den Code in die Zwischenablage', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await pumpWishlo(
        tester,
        feed: FakeFeedRepository(forYou: [sponsored('v1')]),
      );
      await tester.tap(find.byKey(const Key('copy-code-v1')));
      await tester.pump();
      expect(copied, 'WAFFEL15');
      expect(find.text('Code kopiert'), findsOneWidget);
    });

    testWidgets('„Zum Shop“ öffnet den Creator-Link unverändert', (
      tester,
    ) async {
      const creatorLink = 'https://brand.example/p?ref=eva&utm_source=insta';
      final prices = FakePricesRepository(shopUrls: {'v1': creatorLink});
      final links = FakeLinkOpener();
      await pumpWishlo(
        tester,
        feed: FakeFeedRepository(forYou: [sponsored('v1')]),
        prices: prices,
        links: links,
      );
      await tester.tap(find.byKey(const Key('to-shop-v1')));
      await tester.pumpAndSettle();
      expect(links.uris.single.toString(), creatorLink);
    });
  });

  testWidgets(
    '„Ich hab\'s gekauft“: nach „Hab ich schon“, rückgängig machbar',
    (tester) async {
      final repo = FakeFeedRepository(forYou: [feedItem('v1', liked: true)]);
      await pumpWishlo(tester, feed: repo);

      await tester.tap(find.byKey(const Key('bought-v1')));
      await tester.pump();
      expect(repo.reactions.single, ('prod-v1', Reaction.owned, true));
      expect(find.textContaining('Hab ich schon'), findsOneWidget);
      expect(card('v1', find.text('Besorgt')), findsOneWidget);

      // Snackbar fertig einblenden lassen
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('bought-undo')));
      await tester.pumpAndSettle();
      expect(repo.reactions.skip(1), [
        ('prod-v1', Reaction.owned, false),
        ('prod-v1', Reaction.like, true),
      ]);
      expect(card('v1', find.text("Ich hab's gekauft")), findsOneWidget);
    },
  );

  group('Budget-Filter', () {
    testWidgets('lädt den Feed mit dem gewählten Preisband neu', (
      tester,
    ) async {
      final repo = FakeFeedRepository(
        forYou: [
          feedItem('v1', title: 'Siebträger', price: 12994),
          feedItem('v2', title: 'Kartenspiel', price: 1999),
        ],
      );
      await pumpWishlo(tester, feed: repo);
      expect(find.text('Siebträger'), findsOneWidget);

      await tester.tap(find.byKey(const Key('feed-budget')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('budget-lt_25')));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(repo.fetchCalls.last.budget, {PriceBand.under25});
      expect(find.text('Kartenspiel'), findsOneWidget);
      expect(find.text('Siebträger'), findsNothing);
    });

    testWidgets('nichts im Budget: Hinweis und zurücksetzen', (tester) async {
      final repo = FakeFeedRepository(
        forYou: [feedItem('v1', title: 'Siebträger', price: 12994)],
      );
      await pumpWishlo(tester, feed: repo);
      await tester.tap(find.byKey(const Key('feed-budget')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('budget-lt_25')));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(find.text('Keine Videos in diesem Budget.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('budget-reset')));
      await tester.pumpAndSettle();
      expect(repo.fetchCalls.last.budget, isEmpty);
      expect(find.text('Siebträger'), findsOneWidget);
    });
  });

  test('VideoPrice sortiert: mit Preis aufsteigend, ohne Preis am Ende', () {
    final sorted = VideoPrice.sorted([
      videoPrice('a', 'A', position: 1),
      videoPrice('b', 'B', position: 2, price: 3000),
      videoPrice('c', 'C', position: 3, price: 2000),
    ]);
    expect(sorted.map((p) => p.linkId), ['c', 'b', 'a']);
  });
}
