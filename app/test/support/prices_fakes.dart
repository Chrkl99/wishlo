import 'package:wishlo/core/errors/app_failure.dart';
import 'package:wishlo/features/prices/data/prices_repository.dart';
import 'package:wishlo/features/prices/domain/offer.dart';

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
  }) : byProduct = {...?byProduct};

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
}

/// Merkt sich geöffnete Links statt den Browser zu starten.
class FakeLinkOpener {
  final uris = <Uri>[];
  bool result = true;

  Future<bool> call(Uri uri) async {
    uris.add(uri);
    return result;
  }
}
