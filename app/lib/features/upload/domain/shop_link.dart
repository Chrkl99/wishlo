/// Videoart beim Upload.
/// - [wishlo]: 1–3 Shop-Links, Preise werden ausgelesen (Preisvergleich).
/// - [sponsored]: Marken-Deal; Link des Creators bleibt unverändert, Label
///   „Werbung“, kein Preisvergleich.
enum VideoKind {
  wishlo,
  sponsored;

  String get dbValue => name;

  static VideoKind fromDb(String? v) =>
      v == 'sponsored' ? VideoKind.sponsored : VideoKind.wishlo;
}

enum LinkCheckStatus { ok, failed, unavailable }

/// Warum ein Link nicht gelesen werden konnte (Hinweis für den Creator).
enum LinkError {
  invalidUrl('invalid_url'),
  unreadablePage('unreadable_page'),
  noPrice('no_price'),
  amazonNotConfigured('amazon_not_configured'),
  amazonUnknownItem('amazon_unknown_item'),
  timeout('timeout');

  const LinkError(this.code);
  final String code;

  static LinkError? fromCode(String? code) {
    for (final e in values) {
      if (e.code == code) return e;
    }
    return code == null ? null : unreadablePage;
  }
}

/// Ergebnis der Edge Function `shop-links` für einen Link. Preise kommen nur
/// vom Backend – die App zeigt sie an, schickt sie aber nie zurück.
class ShopLinkCheck {
  const ShopLinkCheck({
    required this.inputUrl,
    required this.status,
    this.merchant = '',
    this.title,
    this.imageUrl,
    this.priceCents,
    this.currency,
    this.error,
  });

  final String inputUrl;
  final LinkCheckStatus status;
  final String merchant;
  final String? title;
  final String? imageUrl;
  final int? priceCents;
  final String? currency;
  final LinkError? error;

  bool get isOk => status == LinkCheckStatus.ok;

  factory ShopLinkCheck.fromJson(Map<String, dynamic> json) => ShopLinkCheck(
    inputUrl: json['inputUrl'] as String,
    status: switch (json['status']) {
      'ok' => LinkCheckStatus.ok,
      'unavailable' => LinkCheckStatus.unavailable,
      _ => LinkCheckStatus.failed,
    },
    merchant: json['merchant'] as String? ?? '',
    title: json['title'] as String?,
    imageUrl: json['imageUrl'] as String?,
    priceCents: (json['priceCents'] as num?)?.toInt(),
    currency: json['currency'] as String?,
    error: LinkError.fromCode(json['error'] as String?),
  );
}

/// Höchstzahl der Shop-Links je Videoart.
int maxLinks(VideoKind kind) => kind == VideoKind.wishlo ? 3 : 1;

/// Vollständiger http(s)-Link (Form; was er zeigt, prüft das Backend).
bool looksLikeUrl(String v) {
  final uri = Uri.tryParse(v.trim());
  return uri != null &&
      (uri.scheme == 'https' || uri.scheme == 'http') &&
      uri.host.contains('.') &&
      !v.trim().contains(' ');
}
