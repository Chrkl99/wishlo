/// Ein Shop-Link eines Videos mit aktuellem Preis (oder ohne, wenn der Preis
/// heute nicht gelesen werden konnte). Beträge in Cent.
class VideoPrice {
  const VideoPrice({
    required this.linkId,
    required this.position,
    required this.merchant,
    this.title,
    this.priceCents,
    this.currency = 'EUR',
    this.fetchedAt,
    this.isToday = false,
    this.available = true,
  });

  final String linkId;
  final int position;
  final String merchant;
  final String? title;

  /// Nur gesetzt, wenn der Preis aktuell ist. Nie ein alter Preis.
  final int? priceCents;
  final String currency;
  final DateTime? fetchedAt;
  final bool isToday;

  /// Laut Shop nicht lieferbar.
  final bool available;

  factory VideoPrice.fromJson(Map<String, dynamic> json) => VideoPrice(
    linkId: json['shop_link_id'] as String,
    position: (json['link_position'] as num).toInt(),
    merchant: json['merchant'] as String,
    title: json['title'] as String?,
    priceCents: json['price_cents'] as int?,
    currency: json['currency'] as String? ?? 'EUR',
    fetchedAt: json['fetched_at'] == null
        ? null
        : DateTime.parse(json['fetched_at'] as String),
    isToday: json['is_today'] as bool? ?? false,
    available: json['available'] as bool? ?? true,
  );

  /// Mit Preis zuerst (aufsteigend), dann ohne Preis in Link-Reihenfolge.
  /// Bewusst kein Hinweis "am günstigsten" – nur eine Reihenfolge.
  static List<VideoPrice> sorted(Iterable<VideoPrice> prices) =>
      [...prices]..sort((a, b) {
        final pa = a.priceCents, pb = b.priceCents;
        if (pa != null && pb != null && pa != pb) return pa - pb;
        if (pa != null && pb == null) return -1;
        if (pa == null && pb != null) return 1;
        return a.position - b.position;
      });
}
