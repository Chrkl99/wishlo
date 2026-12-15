import 'package:wishlo/core/errors/app_failure.dart';
import 'package:wishlo/features/prices/data/prices_repository.dart';
import 'package:wishlo/features/prices/domain/offer.dart';
import 'package:wishlo/features/prices/domain/video_price.dart';

Offer offer(
  String id,
  String merchant,
  int price, {
  int shipping = 0,
  String? delivery,
  DateTime? fetchedAt,
  bool stale = false,
}) => Offer(
  id: id,
  merchant: merchant,
  priceCents: price,
  shippingCents: shipping,
  deliveryTime: delivery,
  fetchedAt: fetchedAt ?? DateTime.now(),
  isStale: stale,
);

class FakePricesRepository implements PricesRepository {
  FakePricesRepository({
    Map<String, OfferList>? byProduct,
    this.links = const {},
    this.byVideo = const {},
    this.shopUrls = const {},
  }) : byProduct = {...?byProduct};

  /// videoId → Shop-Links mit Preisen ("Weitere Shops").
  final Map<String, List<VideoPrice>> byVideo;

  /// "videoId" oder "videoId/linkId" → Ziel von "Zum Shop".
  final Map<String, String> shopUrls;
  final shopOpens = <(String videoId, String? linkId)>[];

  final Map<String, OfferList> byProduct;

  /// offerId → Shop-Link; fehlt er, gilt das Angebot als ersetzt (WL404).
  final Map<String, String> links;
  final loads = <String>[];
  final opened = <String>[];
  Object? failLoad;

  @override
  Future<OfferList> offers(String productId) async {
    loads.add(productId);
    if (failLoad != null) throw failLoad!;
    return byProduct[productId] ??
        OfferList(status: OffersStatus.fresh, offers: const []);
  }

  @override
  Future<String> openLink(String offerId) async {
    opened.add(offerId);
    return links[offerId] ?? (throw const AppFailure.notFound());
  }

  @override
  Future<List<VideoPrice>> videoPrices(String videoId) async {
    if (failLoad != null) throw failLoad!;
    return VideoPrice.sorted(byVideo[videoId] ?? const []);
  }

  @override
  Future<String> openShop(String videoId, {String? linkId}) async {
    shopOpens.add((videoId, linkId));
    final key = linkId == null ? videoId : '$videoId/$linkId';
    return shopUrls[key] ?? (throw const AppFailure.notFound());
  }
}

VideoPrice videoPrice(
  String linkId,
  String merchant, {
  int position = 1,
  int? price,
  bool today = true,
  bool available = true,
}) => VideoPrice(
  linkId: linkId,
  position: position,
  merchant: merchant,
  priceCents: price,
  fetchedAt: price == null
      ? null
      : today
      ? DateTime.now()
      : DateTime.now().subtract(const Duration(hours: 30)),
  isToday: price != null && today,
  available: available,
);

/// Merkt sich geöffnete Links statt den Browser zu starten.
class FakeLinkOpener {
  final uris = <Uri>[];
  bool result = true;

  Future<bool> call(Uri uri) async {
    uris.add(uri);
    return result;
  }
}
