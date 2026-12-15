import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:wishlo/core/i18n/generated/app_localizations_de.dart';
import 'package:wishlo/features/feed/domain/feed_item.dart';
import 'package:wishlo/features/prices/domain/price_stand.dart';
import 'package:wishlo/features/upload/domain/shop_link.dart';

void main() {
  final l10n = AppLocalizationsDe();
  setUpAll(() => initializeDateFormatting('de'));

  test('"Preis von heute" oder "Stand: Datum"', () {
    expect(
      priceStandLabel(l10n, true, DateTime(2026, 12, 15)),
      'Preis von heute',
    );
    expect(
      priceStandLabel(l10n, false, DateTime(2026, 12, 14, 3)),
      'Stand: 14.12.2026',
    );
    expect(
      isSameDay(DateTime(2026, 12, 15, 1), DateTime(2026, 12, 15, 23)),
      isTrue,
    );
    expect(
      isSameDay(DateTime(2026, 12, 14, 23), DateTime(2026, 12, 15, 1)),
      isFalse,
    );
  });

  test('Feed liefert Preis mit Shop, Stand, Preisband und Videoart', () {
    final item = FeedItem.fromJson({
      'video_id': 'v1',
      'creator_profile_id': 'p1',
      'creator_name': 'Eva',
      'product_id': 'c1',
      'product_title': 'Espresso',
      'price_from_cents': 12499,
      'currency': 'EUR',
      'price_merchant': 'Shop Süd',
      'price_fetched_at': '2026-12-15T03:12:00Z',
      'price_is_today': true,
      'price_band': 'gte_100',
      'kind': 'sponsored',
      'brand': 'Barista Co.',
      'discount_code': 'EVA10',
    });
    expect(
      [
        item.priceMerchant,
        item.priceIsToday,
        item.priceBand,
        item.kind,
        item.brand,
        item.discountCode,
      ],
      [
        'Shop Süd',
        true,
        'gte_100',
        VideoKind.sponsored,
        'Barista Co.',
        'EVA10',
      ],
    );
    expect(item.priceFetchedAt, DateTime.utc(2026, 12, 15, 3, 12));
    final none = FeedItem.fromJson({
      'video_id': 'v2',
      'creator_profile_id': 'p1',
      'creator_name': 'Eva',
      'product_id': 'c1',
      'product_title': 'Espresso',
    });
    expect(
      [none.priceFetchedAt, none.priceIsToday, none.kind],
      [null, false, VideoKind.wishlo],
    );
  });
}
