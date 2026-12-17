import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlo/features/feed/domain/feed_item.dart';
import 'package:wishlo/features/feed/domain/price_band.dart';
import 'package:wishlo/features/prices/domain/offer.dart';
import 'package:wishlo/features/prices/domain/video_price.dart';
import 'package:wishlo/features/search/domain/search_models.dart';
import 'package:wishlo/features/upload/domain/shop_link.dart';

import '../../support/fakes.dart';
import '../../support/feed_fakes.dart';
import '../../support/prices_fakes.dart';
import '../../support/search_fakes.dart';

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
    testWidgets('schmale Zeile: Titel und ab-Preis, keine Shop-Knöpfe', (
      tester,
    ) async {
      await pumpWishlo(
        tester,
        feed: FakeFeedRepository(forYou: [feedItem('v1', title: 'Siebträger')]),
      );
      expect(card('v1', find.text('Siebträger')), findsOneWidget);
      expect(
        card('v1', find.textContaining(RegExp(r'^ab 129,94.€$'))),
        findsOneWidget,
      );
      // Shops, Preisvergleich und Provisionshinweis erst auf der Produktseite
      expect(find.text('Zum Shop'), findsNothing);
      expect(find.text('Weitere Shops'), findsNothing);
      expect(find.byKey(const Key('copy-code-v1')), findsNothing);
      expect(find.byKey(const Key('sponsored-label-v1')), findsNothing);
    });

    testWidgets('ohne aktuellen Preis: „Preis im Shop“', (tester) async {
      await pumpWishlo(
        tester,
        feed: FakeFeedRepository(forYou: [feedItem('v1', price: null)]),
      );
      expect(card('v1', find.text('Preis im Shop')), findsOneWidget);
    });

    testWidgets(
      'Produktseite: „Wo am günstigsten?“ öffnet direkt den günstigsten Shop',
      (tester) async {
        final prices = FakePricesRepository(
          byProduct: {
            'prod-v1': OfferList(
              status: OffersStatus.fresh,
              offers: [
                offer('o-sued', 'Shop Süd', 12494),
                offer('o-nord', 'Shop Nord', 12999),
              ],
            ),
          },
          links: {
            'o-sued': 'https://sued.example/x',
            'o-nord': 'https://nord.example/x',
          },
        );
        final links = FakeLinkOpener();
        await pumpWishlo(
          tester,
          feed: FakeFeedRepository(forYou: [feedItem('v1')]),
          prices: prices,
          links: links,
          search: FakeSearchRepository(
            pages: {
              'prod-v1': const ProductPage(
                id: 'prod-v1',
                title: 'Siebträger',
                categorySlug: 'kitchen',
                priceFromCents: 12494,
              ),
            },
          ),
        );
        await tester.tap(find.byKey(const Key('product-open-v1')));
        await tester.pumpAndSettle();
        expect(find.text('Wo am günstigsten?'), findsOneWidget);

        await tester.tap(find.byKey(const Key('product-compare')));
        await tester.pumpAndSettle();
        // Klick läuft über das Backend (Zählung, Affiliate-Link)
        expect(prices.opened, ['o-sued']);
        expect(links.uris.single.toString(), 'https://sued.example/x');
        expect(find.byKey(const Key('offers-redirect')), findsOneWidget);

        // „Andere Shops“: ganze Liste mit Provisionshinweis
        await tester.tap(find.text('Andere Shops'));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('offer-o-nord')), findsOneWidget);
      },
    );

    testWidgets('Link kaputt: Hinweis statt Absturz', (tester) async {
      final links = FakeLinkOpener()..result = false;
      await pumpWishlo(
        tester,
        feed: FakeFeedRepository(forYou: [sponsored('v1')]),
        prices: FakePricesRepository(shopUrls: {'v1': 'https://x.example'}),
        links: links,
      );
      await tester.tap(find.byKey(const Key('product-open-v1')));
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
      expect(card('v1', find.text('Code WAFFEL15')), findsOneWidget);
      expect(find.textContaining('ab '), findsNothing);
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

    testWidgets('Antippen öffnet den Creator-Link unverändert', (tester) async {
      const creatorLink = 'https://brand.example/p?ref=eva&utm_source=insta';
      final prices = FakePricesRepository(shopUrls: {'v1': creatorLink});
      final links = FakeLinkOpener();
      await pumpWishlo(
        tester,
        feed: FakeFeedRepository(forYou: [sponsored('v1')]),
        prices: prices,
        links: links,
      );
      await tester.tap(find.byKey(const Key('product-open-v1')));
      await tester.pumpAndSettle();
      expect(prices.shopOpens, [('v1', null)], reason: 'Klick wird gezählt');
      expect(links.uris.single.toString(), creatorLink);
    });
  });

  testWidgets('„Hab ich schon“ im Geschenk-Menü ersetzt „Ich hab\'s gekauft“', (
    tester,
  ) async {
    final repo = FakeFeedRepository(forYou: [feedItem('v1', liked: true)]);
    await pumpWishlo(tester, feed: repo);
    expect(find.text("Ich hab's gekauft"), findsNothing);

    await tester.tap(find.byKey(const Key('action-gift')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('action-owned')));
    await tester.pumpAndSettle();
    expect(repo.reactions.single, ('prod-v1', Reaction.owned, true));
  });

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
