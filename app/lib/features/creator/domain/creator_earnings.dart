import '../../upload/domain/shop_link.dart';

/// Einnahmen eines Creators (nur eigene Zahlen, vom Backend). Beträge in Cent,
/// immer der Anteil des Creators.
class CreatorEarnings {
  const CreatorEarnings({
    required this.commissionBp,
    required this.minPayoutCents,
    required this.returnDays,
    required this.totals,
    this.payoutAccount,
    this.videos = const [],
    this.payouts = const [],
  });

  final int commissionBp;
  final int minPayoutCents;
  final int returnDays;

  /// Status des Stripe-Auszahlungskontos: pending, verified, restricted
  /// oder null (noch keins).
  final String? payoutAccount;
  final EarningsTotals totals;
  final List<VideoEarnings> videos;
  final List<CreatorPayout> payouts;

  bool get payoutReady => payoutAccount == 'verified';

  factory CreatorEarnings.fromJson(Map<String, dynamic> j) => CreatorEarnings(
    commissionBp: (j['commission_bp'] as num).toInt(),
    minPayoutCents: (j['min_payout_cents'] as num).toInt(),
    returnDays: (j['return_days'] as num).toInt(),
    payoutAccount: j['payout_account'] as String?,
    totals: EarningsTotals.fromJson(
      (j['totals'] as Map? ?? const {}).cast<String, dynamic>(),
    ),
    videos: [
      for (final v in j['videos'] as List? ?? const [])
        VideoEarnings.fromJson((v as Map).cast<String, dynamic>()),
    ],
    payouts: [
      for (final p in j['payouts'] as List? ?? const [])
        CreatorPayout.fromJson((p as Map).cast<String, dynamic>()),
    ],
  );
}

int _int(Object? v) => (v as num?)?.toInt() ?? 0;

class EarningsTotals {
  const EarningsTotals({
    this.clicks = 0,
    this.purchases = 0,
    this.openCents = 0,
    this.confirmedCents = 0,
    this.payableCents = 0,
    this.paidCents = 0,
  });

  final int clicks;
  final int purchases;

  /// Vom Shop noch nicht bestätigt.
  final int openCents;

  /// Bestätigt (inklusive bereits ausgezahlt).
  final int confirmedCents;

  /// Bestätigt, Rückgabefrist vorbei, noch nicht ausgezahlt.
  final int payableCents;
  final int paidCents;

  factory EarningsTotals.fromJson(Map<String, dynamic> j) => EarningsTotals(
    clicks: _int(j['clicks']),
    purchases: _int(j['purchases']),
    openCents: _int(j['open_cents']),
    confirmedCents: _int(j['confirmed_cents']),
    payableCents: _int(j['payable_cents']),
    paidCents: _int(j['paid_cents']),
  );
}

class VideoEarnings {
  const VideoEarnings({
    required this.videoId,
    required this.kind,
    this.caption,
    this.productTitle,
    this.thumbnailUrl,
    this.clicks = 0,
    this.purchases = 0,
    this.openCents = 0,
    this.confirmedCents = 0,
  });

  final String videoId;
  final VideoKind kind;
  final String? caption;
  final String? productTitle;
  final String? thumbnailUrl;
  final int clicks;
  final int purchases;
  final int openCents;
  final int confirmedCents;

  String get title => (caption?.trim().isNotEmpty ?? false)
      ? caption!.trim()
      : productTitle ?? '';

  factory VideoEarnings.fromJson(Map<String, dynamic> j) => VideoEarnings(
    videoId: j['video_id'] as String,
    kind: j['kind'] == 'sponsored' ? VideoKind.sponsored : VideoKind.wishlo,
    caption: j['caption'] as String?,
    productTitle: j['product_title'] as String?,
    thumbnailUrl: j['thumbnail_url'] as String?,
    clicks: _int(j['clicks']),
    purchases: _int(j['purchases']),
    openCents: _int(j['open_cents']),
    confirmedCents: _int(j['confirmed_cents']),
  );
}

class CreatorPayout {
  const CreatorPayout({
    required this.month,
    required this.amountCents,
    required this.status,
  });

  final DateTime month;
  final int amountCents;

  /// pending, paid, failed
  final String status;

  factory CreatorPayout.fromJson(Map<String, dynamic> j) => CreatorPayout(
    month: DateTime.parse(j['month'] as String),
    amountCents: _int(j['amount_cents']),
    status: j['status'] as String,
  );
}
