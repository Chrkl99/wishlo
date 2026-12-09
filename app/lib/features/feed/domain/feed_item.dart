/// Tabs oben im Feed.
enum FeedTab {
  forYou('for_you'),
  friends('friends');

  const FeedTab(this.dbValue);
  final String dbValue;
}

/// Reaktionen auf ein Produkt (schließen sich im Backend gegenseitig aus).
enum Reaction {
  like('like'),
  owned('owned'),
  notInterested('not_interested');

  const Reaction(this.dbValue);
  final String dbValue;
}

/// Warum ein Video im Tab "Freunde" auftaucht.
enum FriendActivity {
  created,
  liked;

  static FriendActivity? fromDb(String? v) => switch (v) {
    'created' => created,
    'liked' => liked,
    _ => null,
  };
}

class FeedCreator {
  const FeedCreator({
    required this.profileId,
    required this.name,
    this.handle,
    this.avatarUrl,
    this.avatarPreset,
  });

  final String profileId;
  final String name;
  final String? handle;
  final String? avatarUrl;
  final String? avatarPreset;
}

/// Ein Video im Feed mit Produkt, "Preis ab" und meinem Zustand.
class FeedItem {
  const FeedItem({
    required this.videoId,
    required this.creator,
    required this.productId,
    required this.productTitle,
    this.playbackId,
    this.thumbnailUrl,
    this.duration,
    this.caption,
    this.overlayText,
    this.isAd = false,
    this.categorySlug,
    this.productBrand,
    this.productImageUrl,
    this.priceFromCents,
    this.currency = 'EUR',
    this.likeCount = 0,
    this.commentCount = 0,
    this.liked = false,
    this.owned = false,
    this.saved = false,
    this.earmarked = false,
    this.friendName,
    this.friendActivity,
  });

  final String videoId;
  final String? playbackId;
  final String? thumbnailUrl;
  final Duration? duration;
  final String? caption;

  /// Kurzer Text, den die App über das Video legt (Text-Overlay beim Upload).
  final String? overlayText;
  final bool isAd;
  final String? categorySlug;
  final FeedCreator creator;
  final String productId;
  final String productTitle;
  final String? productBrand;
  final String? productImageUrl;
  final int? priceFromCents;
  final String currency;
  final int likeCount;
  final int commentCount;
  final bool liked;
  final bool owned;
  final bool saved;
  final bool earmarked;
  final String? friendName;
  final FriendActivity? friendActivity;

  factory FeedItem.fromJson(Map<String, dynamic> json) {
    final durationMs = json['duration_ms'] as int?;
    return FeedItem(
      videoId: json['video_id'] as String,
      playbackId: json['playback_id'] as String?,
      thumbnailUrl: json['thumbnail_url'] as String?,
      duration: durationMs == null ? null : Duration(milliseconds: durationMs),
      caption: json['caption'] as String?,
      overlayText: json['overlay_text'] as String?,
      isAd: json['is_ad'] as bool? ?? false,
      categorySlug: json['category_slug'] as String?,
      creator: FeedCreator(
        profileId: json['creator_profile_id'] as String,
        name: json['creator_name'] as String,
        handle: json['creator_handle'] as String?,
        avatarUrl: json['creator_avatar_url'] as String?,
        avatarPreset: json['creator_avatar_preset'] as String?,
      ),
      productId: json['product_id'] as String,
      productTitle: json['product_title'] as String,
      productBrand: json['product_brand'] as String?,
      productImageUrl: json['product_image_url'] as String?,
      priceFromCents: json['price_from_cents'] as int?,
      currency: json['currency'] as String? ?? 'EUR',
      likeCount: json['like_count'] as int? ?? 0,
      commentCount: json['comment_count'] as int? ?? 0,
      liked: json['liked'] as bool? ?? false,
      owned: json['owned'] as bool? ?? false,
      saved: json['saved'] as bool? ?? false,
      earmarked: json['earmarked'] as bool? ?? false,
      friendName: json['friend_name'] as String?,
      friendActivity: FriendActivity.fromDb(json['friend_activity'] as String?),
    );
  }

  FeedItem copyWith({
    bool? liked,
    bool? owned,
    bool? saved,
    bool? earmarked,
    int? likeCount,
    int? commentCount,
  }) => FeedItem(
    videoId: videoId,
    playbackId: playbackId,
    thumbnailUrl: thumbnailUrl,
    duration: duration,
    caption: caption,
    overlayText: overlayText,
    isAd: isAd,
    categorySlug: categorySlug,
    creator: creator,
    productId: productId,
    productTitle: productTitle,
    productBrand: productBrand,
    productImageUrl: productImageUrl,
    priceFromCents: priceFromCents,
    currency: currency,
    likeCount: likeCount ?? this.likeCount,
    commentCount: commentCount ?? this.commentCount,
    liked: liked ?? this.liked,
    owned: owned ?? this.owned,
    saved: saved ?? this.saved,
    earmarked: earmarked ?? this.earmarked,
    friendName: friendName,
    friendActivity: friendActivity,
  );

  /// Zustand nach dem Setzen einer Reaktion (wie im Backend: exklusiv).
  FeedItem withReaction(Reaction reaction, {required bool on}) {
    final wasLiked = liked;
    final nowLiked = reaction == Reaction.like ? on : (on ? false : liked);
    final nowOwned = reaction == Reaction.owned ? on : (on ? false : owned);
    final delta = (nowLiked ? 1 : 0) - (wasLiked ? 1 : 0);
    return copyWith(
      liked: nowLiked,
      owned: nowOwned,
      likeCount: (likeCount + delta).clamp(0, 1 << 31),
    );
  }
}

/// Ein Angebot aus dem Preisvergleich (Beträge in Cent).
class Offer {
  const Offer({
    required this.merchant,
    required this.priceCents,
    required this.shippingCents,
    required this.url,
    this.currency = 'EUR',
    this.deliveryTime,
  });

  final String merchant;
  final int priceCents;
  final int shippingCents;
  final String currency;
  final String? deliveryTime;
  final String url;

  int get totalCents => priceCents + shippingCents;

  factory Offer.fromJson(Map<String, dynamic> json) => Offer(
    merchant: json['merchant'] as String,
    priceCents: json['price_cents'] as int,
    shippingCents: json['shipping_cents'] as int? ?? 0,
    currency: json['currency'] as String? ?? 'EUR',
    deliveryTime: json['delivery_time'] as String?,
    url: (json['affiliate_url'] ?? json['url']) as String,
  );
}

class SaveFolder {
  const SaveFolder({required this.id, required this.name});
  final String id;
  final String name;
}

/// "Für jemanden vormerken" – nur für mich sichtbar.
class Earmark {
  const Earmark({required this.id, this.forProfileId, this.forName});

  final String id;
  final String? forProfileId;

  /// Name des Freundes oder freier Text ("Mama").
  final String? forName;
}

enum ReportTarget {
  video('video'),
  comment('comment');

  const ReportTarget(this.dbValue);
  final String dbValue;
}

enum ReportReason { spam, offensive, inappropriate, dangerous, other }
