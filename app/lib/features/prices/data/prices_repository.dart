import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../domain/offer.dart';
import '../domain/video_price.dart';

part 'prices_repository.g.dart';

/// Preise der Shop-Links (täglich im Backend abgerufen; die App liest nur).
abstract interface class PricesRepository {
  Future<OfferList> offers(String productId);

  /// Zählt den Klick (anonym) und liefert den Shop-Link (Affiliate).
  Future<String> openLink(String offerId);

  /// Alle Shop-Links eines Videos mit aktuellem Preis ("Weitere Shops").
  Future<List<VideoPrice>> videoPrices(String videoId);

  /// "Zum Shop": zählt den Klick und liefert das Ziel. Ohne [linkId] wählt
  /// das Backend den Link (Wishlo: niedrigster aktueller Preis; gesponsert:
  /// der Link des Creators, unverändert).
  Future<String> openShop(String videoId, {String? linkId});
}

class SupabasePricesRepository implements PricesRepository {
  SupabasePricesRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<OfferList> offers(String productId) => guard(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'get_offers',
      params: {'p_product_id': productId, 'p_country': 'DE'},
    );
    return OfferList(
      status: OffersStatus.fresh,
      offers: [for (final r in rows) Offer.fromJson(r as Map<String, dynamic>)],
    );
  });

  @override
  Future<String> openLink(String offerId) => guard(
    () async => await _client.rpc<String>(
      'open_offer',
      params: {'p_offer_id': offerId, 'p_source': 'app'},
    ),
  );

  @override
  Future<List<VideoPrice>> videoPrices(String videoId) => guard(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'get_video_prices',
      params: {'p_video_id': videoId},
    );
    return VideoPrice.sorted([
      for (final r in rows) VideoPrice.fromJson(r as Map<String, dynamic>),
    ]);
  });

  @override
  Future<String> openShop(String videoId, {String? linkId}) => guard(
    () async => await _client.rpc<String>(
      'open_shop_link',
      params: {'p_video_id': videoId, 'p_link_id': ?linkId, 'p_source': 'app'},
    ),
  );
}

@riverpod
PricesRepository pricesRepository(Ref ref) =>
    SupabasePricesRepository(ref.watch(supabaseClientProvider));

/// Öffnet Shop-Links im In-App-Browser (Custom Tabs / Safari View
/// Controller); klappt das nicht, im externen Browser. Austauschbar in Tests.
typedef LinkOpener = Future<bool> Function(Uri uri);

@riverpod
LinkOpener linkOpener(Ref ref) => (uri) async {
  try {
    if (await launchUrl(uri, mode: LaunchMode.inAppBrowserView)) return true;
  } catch (_) {
    // Kein In-App-Browser verfügbar: extern versuchen
  }
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
};
