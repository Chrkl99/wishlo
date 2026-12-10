import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../domain/offer.dart';

part 'prices_repository.g.dart';

/// Preisvergleich: immer über das eigene Backend (Edge Function `offers`),
/// nie direkt bei idealo.
abstract interface class PricesRepository {
  Future<OfferList> offers(String productId);

  /// Zählt den Klick (anonym) und liefert den Shop-Link (Affiliate).
  Future<String> openLink(String offerId);
}

class SupabasePricesRepository implements PricesRepository {
  SupabasePricesRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<OfferList> offers(String productId) => guard(() async {
    try {
      final res = await _client.functions.invoke(
        'offers',
        body: {'product_id': productId, 'country': 'DE'},
      );
      return OfferList.fromJson(res.data as Map<String, dynamic>);
    } on FunctionException catch (e) {
      // Function nicht erreichbar: wenigstens den gespeicherten Stand zeigen
      if (e.status < 500) rethrow;
      final rows = await _client.rpc<List<dynamic>>(
        'get_offers',
        params: {'p_product_id': productId, 'p_country': 'DE'},
      );
      return OfferList(
        status: OffersStatus.error,
        offers: [
          for (final r in rows) Offer.fromJson(r as Map<String, dynamic>),
        ],
      );
    }
  });

  @override
  Future<String> openLink(String offerId) => guard(
    () async => await _client.rpc<String>(
      'open_offer',
      params: {'p_offer_id': offerId, 'p_source': 'app'},
    ),
  );
}

@riverpod
PricesRepository pricesRepository(Ref ref) =>
    SupabasePricesRepository(ref.watch(supabaseClientProvider));

/// Öffnet Shop-Links im In-App-Browser: man bleibt in Wishlo und kommt mit
/// "Fertig" zurück (austauschbar in Tests).
typedef LinkOpener = Future<bool> Function(Uri uri);

@riverpod
LinkOpener linkOpener(Ref ref) =>
    (uri) => launchUrl(
      uri,
      mode: LaunchMode.inAppBrowserView,
    ).catchError((_) => false);
