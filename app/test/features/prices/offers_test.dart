import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlo/core/errors/app_failure.dart';
import 'package:wishlo/features/prices/domain/offer.dart';
import 'package:wishlo/features/prices/presentation/offers_sheet.dart';
import 'package:wishlo/features/wishlist/domain/wish.dart';

import '../../support/fakes.dart';
import '../../support/feed_fakes.dart';
import '../../support/prices_fakes.dart';
import '../../support/wishlist_fakes.dart';

OfferList fresh(List<Offer> offers, [OffersStatus s = OffersStatus.fresh]) =>
    OfferList(status: s, offers: offers);

/// Öffnet den Preisvergleich eines Produkts (wie aus Wunschliste, Chat und
/// Produktseite) über dem Feed.
Future<void> openOffers(WidgetTester tester) async {
  // Im Feed führt die Produktzeile zur Produktseite, dort "Wo am günstigsten?"
  final context = tester.element(find.byKey(const Key('product-open-v1')));
  unawaited(
    OffersSheet.show(context, productId: 'prod-v1', productTitle: 'Produkt v1'),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('Domäne', () {
    test('Offer.fromJson und Gesamtpreis', () {
      final o = Offer.fromJson({
        'id': 'o1',
        'merchant': 'Shop Süd',
        'price_cents': 12499,
        'shipping_cents': 495,
        'total_cents': 12994,
        'currency': 'EUR',
        'delivery_time': '3–5 Tage',
        'fetched_at': '2026-12-09T10:00:00Z',
        'is_stale': true,
      });
      expect(o.totalCents, 12994);
      expect(o.isStale, isTrue);
      expect(o.deliveryTime, '3–5 Tage');
    });

    test('OfferList sortiert nach Gesamtpreis und kennt den Stand', () {
      final list = OfferList.fromJson({
        'status': 'refreshed',
        'offers': [
          {
            'id': 'a',
            'merchant': 'Nord',
            'price_cents': 12999,
            'shipping_cents': 0,
            'fetched_at': '2026-12-09T10:00:00Z',
          },
          {
            'id': 'b',
            'merchant': 'Süd',
            'price_cents': 12499,
            'shipping_cents': 495,
            'fetched_at': '2026-12-09T09:00:00Z',
          },
        ],
      });
      expect(list.status, OffersStatus.refreshed);
      expect(list.offers.map((o) => o.merchant), ['Süd', 'Nord']);
      expect(list.fetchedAt, DateTime.parse('2026-12-09T09:00:00Z'));
      expect(list.isStale, isFalse);
      expect(list.showsLastKnown, isFalse);
    });

    test('Unbekannter Status gilt als Fehler (letzter Stand)', () {
      expect(OffersStatus.fromDb('quatsch'), OffersStatus.error);
      expect(fresh(const [], OffersStatus.limited).showsLastKnown, isTrue);
    });
  });

  group('Preise vergleichen', () {
    testWidgets(
      'listet nach Preis, ohne „am günstigsten“, kennzeichnet Werbung, öffnet Link',
      (tester) async {
        final prices = FakePricesRepository(
          byProduct: {
            'prod-v1': fresh([
              offer('o-nord', 'Shop Nord', 12999, delivery: '1–2 Tage'),
              offer('o-sued', 'Shop Süd', 12499, shipping: 495),
            ], OffersStatus.refreshed),
          },
          links: {'o-sued': 'https://partner.example/c?id=sued'},
        );
        final links = FakeLinkOpener();
        await pumpWishlo(
          tester,
          feed: FakeFeedRepository(forYou: [feedItem('v1')]),
          prices: prices,
          links: links,
        );
        await openOffers(tester);

        expect(prices.loads, ['prod-v1']);
        final sued = tester.getTopLeft(find.text('Shop Süd'));
        final nord = tester.getTopLeft(find.text('Shop Nord'));
        expect(sued.dy, lessThan(nord.dy));
        expect(find.textContaining('günstigsten'), findsNothing);
        expect(
          find.descendant(
            of: find.byKey(const Key('offer-o-sued')),
            matching: find.textContaining(RegExp(r'^124,99.€$')),
          ),
          findsOneWidget,
        );
        expect(find.text('zzgl. Versand'), findsOneWidget);
        expect(find.text('zzgl. Versand · 1–2 Tage'), findsOneWidget);
        expect(find.text('Anzeige'), findsOneWidget);
        expect(find.textContaining('Affiliate-Links'), findsOneWidget);
        expect(find.text('Preis von heute'), findsOneWidget);
        expect(find.byKey(const Key('offers-stale')), findsNothing);

        await tester.tap(find.byKey(const Key('offer-o-sued')));
        await tester.pumpAndSettle();
        expect(prices.opened, ['o-sued']);
        expect(
          links.uris.single.toString(),
          'https://partner.example/c?id=sued',
        );
      },
    );

    testWidgets('Preise von gestern: Hinweis und Stand mit Datum', (
      tester,
    ) async {
      final old = DateTime.now().subtract(const Duration(days: 1));
      await pumpWishlo(
        tester,
        feed: FakeFeedRepository(forYou: [feedItem('v1')]),
        prices: FakePricesRepository(
          byProduct: {
            'prod-v1': fresh([
              offer('o1', 'Shop Nord', 12999, fetchedAt: old, stale: true),
            ]),
          },
        ),
      );
      await openOffers(tester);
      expect(find.byKey(const Key('offers-stale')), findsOneWidget);
      expect(
        find.text('Stand: ${old.day}.${old.month}.${old.year}'),
        findsOneWidget,
      );
    });

    testWidgets('Limit oder Quelle weg: letzter bekannter Stand', (
      tester,
    ) async {
      await pumpWishlo(
        tester,
        feed: FakeFeedRepository(forYou: [feedItem('v1')]),
        prices: FakePricesRepository(
          byProduct: {
            'prod-v1': fresh([
              offer('o1', 'Shop Nord', 12999, stale: true),
            ], OffersStatus.limited),
          },
        ),
      );
      await openOffers(tester);
      expect(find.byKey(const Key('offers-last-known')), findsOneWidget);
      expect(find.byKey(const Key('offers-stale')), findsNothing);
    });

    testWidgets('Abruf läuft noch und nichts im Speicher', (tester) async {
      await pumpWishlo(
        tester,
        feed: FakeFeedRepository(forYou: [feedItem('v1')]),
        prices: FakePricesRepository(
          byProduct: {'prod-v1': fresh(const [], OffersStatus.busy)},
        ),
      );
      await openOffers(tester);
      expect(
        find.text(
          'Die Preise werden gerade aktualisiert. Schau gleich noch mal rein.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('Ersetztes Angebot: Liste wird neu geladen', (tester) async {
      final prices = FakePricesRepository(
        byProduct: {
          'prod-v1': fresh([offer('o-alt', 'Shop Nord', 12999)]),
        },
      );
      await pumpWishlo(
        tester,
        feed: FakeFeedRepository(forYou: [feedItem('v1')]),
        prices: prices,
      );
      await openOffers(tester);
      await tester.tap(find.byKey(const Key('offer-o-alt')));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Die Angebote haben sich geändert. Die Liste ist jetzt aktuell.',
        ),
        findsOneWidget,
      );
      expect(prices.loads, hasLength(2));
    });

    testWidgets('Fehler: Nochmal versuchen lädt neu', (tester) async {
      final prices = FakePricesRepository()
        ..failLoad = const AppFailure.network();
      await pumpWishlo(
        tester,
        feed: FakeFeedRepository(forYou: [feedItem('v1')]),
        prices: prices,
      );
      await openOffers(tester);
      prices.failLoad = null;
      await tester.tap(find.byKey(const Key('offers-retry')));
      await tester.pumpAndSettle();
      expect(prices.loads, hasLength(2));
      expect(
        find.textContaining('Gerade keine aktuellen Preise'),
        findsOneWidget,
      );
    });

    testWidgets('auch aus dem Wunschprofil erreichbar', (tester) async {
      final prices = FakePricesRepository(
        byProduct: {
          'prod-a1': fresh([offer('o1', 'Kaffeewelt', 11999)]),
        },
      );
      await pumpWishlo(
        tester,
        prices: prices,
        wishes: FakeWishlistRepository(
          overviews: {
            'p-anna': const ProfileOverview(
              id: 'p-anna',
              name: 'Anna',
              isChild: false,
              isManager: true,
              isMe: true,
            ),
          },
          lists: {
            'p-anna': [
              const Wishlist(id: 'l-anna', kind: WishlistKind.standard),
            ],
          },
          items: {
            'l-anna': [wish('a1', title: 'Espressomaschine')],
          },
        ),
      );
      await tester.tap(find.byIcon(Icons.card_giftcard_outlined));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('wish-i-a1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('wish-i-a1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('wish-offers')));
      await tester.pumpAndSettle();

      expect(prices.loads, ['prod-a1']);
      expect(find.text('Kaffeewelt'), findsOneWidget);
    });
  });
}
