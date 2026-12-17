/// Ein Angebot aus dem Preisvergleich. Beträge in Cent.
class Offer {
  const Offer({
    required this.id,
    required this.merchant,
    required this.priceCents,
    required this.shippingCents,
    required this.fetchedAt,
    this.currency = 'EUR',
    this.deliveryTime,
    this.isStale = false,
  });

  final String id;
  final String merchant;
  final int priceCents;
  final int shippingCents;
  final String currency;
  final String? deliveryTime;
  final DateTime fetchedAt;

  /// Nicht von heute (die App zeigt dann „Stand: Datum“).
  final bool isStale;

  int get totalCents => priceCents + shippingCents;

  factory Offer.fromJson(Map<String, dynamic> json) => Offer(
    id: json['id'] as String,
    merchant: json['merchant'] as String,
    priceCents: json['price_cents'] as int,
    shippingCents: json['shipping_cents'] as int? ?? 0,
    currency: json['currency'] as String? ?? 'EUR',
    deliveryTime: json['delivery_time'] as String?,
    fetchedAt: DateTime.parse(json['fetched_at'] as String),
    isStale: json['is_stale'] as bool? ?? false,
  );
}

/// Was beim Laden passiert ist (vom Backend).
enum OffersStatus {
  fresh,
  refreshed,

  /// Ein anderer Abruf läuft gerade.
  busy,

  /// Stundenlimit erreicht: letzter bekannter Stand.
  limited,

  /// Quelle nicht erreichbar: letzter bekannter Stand.
  error;

  static OffersStatus fromDb(String? v) => switch (v) {
    'fresh' => fresh,
    'refreshed' => refreshed,
    'busy' => busy,
    'limited' => limited,
    _ => error,
  };
}

class OfferList {
  OfferList({required this.status, required List<Offer> offers})
    : offers = [...offers]..sort((a, b) => a.totalCents - b.totalCents);

  final OffersStatus status;

  /// Nach Preis sortiert (ohne Versand).
  final List<Offer> offers;

  bool get isStale => offers.any((o) => o.isStale);

  /// Stand der Preise (ältestes Angebot).
  DateTime? get fetchedAt => offers.isEmpty
      ? null
      : offers.map((o) => o.fetchedAt).reduce((a, b) => a.isBefore(b) ? a : b);

  /// Hinweis, dass nicht der aktuelle Stand gezeigt wird.
  bool get showsLastKnown =>
      status == OffersStatus.limited ||
      status == OffersStatus.error ||
      status == OffersStatus.busy;

  factory OfferList.fromJson(Map<String, dynamic> json) => OfferList(
    status: OffersStatus.fromDb(json['status'] as String?),
    offers: [
      for (final o in json['offers'] as List? ?? const [])
        Offer.fromJson(o as Map<String, dynamic>),
    ],
  );
}
