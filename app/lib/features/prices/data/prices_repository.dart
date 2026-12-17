import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/analytics/analytics.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../profile/presentation/my_profiles_controller.dart';
import '../domain/offer.dart';
import '../domain/video_price.dart';

part 'prices_repository.g.dart';

/// Preise der Shop-Links (täglich im Backend abgerufen; die App liest nur).
abstract interface class PricesRepository {
  Future<OfferList> offers(String productId);

  /// Klick auf ein Angebot (Preisvergleich eines Produkts): zählt den Klick
  /// und liefert den Provisionslink.
  Future<String> openLink(String offerId);

  /// Alle Shop-Links eines Videos mit aktuellem Preis ("Weitere Shops").
  Future<List<VideoPrice>> videoPrices(String videoId);

  /// "Zum Shop": zählt den Klick und liefert das Ziel. Ohne [linkId] wählt
  /// das Backend den Link (Wishlo: niedrigster aktueller Preis; gesponsert:
  /// der Link des Creators, unverändert).
  Future<String> openShop(String videoId, {String? linkId});
}

/// Wer klickt: aktives Profil und ob Tracking erlaubt ist. Ohne Einwilligung
/// wird das Profil nicht mitgeschickt (der Klick zählt dann anonym).
typedef ClickContext = ({String? profileId, bool consent});

class SupabasePricesRepository implements PricesRepository {
  SupabasePricesRepository(this._client, this._context);

  final SupabaseClient _client;
  final ClickContext Function() _context;

  /// Jeder Shop-Klick läuft über die Edge Function `shop-click`
  /// (Zählung, Provisionslink mit Klick-ID).
  Future<String> _click({String? videoId, String? linkId}) => guard(() async {
    final ctx = _context();
    final res = await _client.functions.invoke(
      'shop-click',
      body: {
        'video_id': ?videoId,
        'link_id': ?linkId,
        'consent': ctx.consent,
        if (ctx.consent) 'profile_id': ?ctx.profileId,
      },
    );
    return (res.data as Map)['url'] as String;
  });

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

  /// Angebots-ID = ID des Shop-Links.
  @override
  Future<String> openLink(String offerId) => _click(linkId: offerId);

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
  Future<String> openShop(String videoId, {String? linkId}) =>
      _click(videoId: videoId, linkId: linkId);
}

@riverpod
PricesRepository pricesRepository(Ref ref) => SupabasePricesRepository(
  ref.watch(supabaseClientProvider),
  () => (
    profileId: ref.read(activeProfileProvider)?.id,
    consent: ref.read(analyticsConsentProvider) ?? false,
  ),
);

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
