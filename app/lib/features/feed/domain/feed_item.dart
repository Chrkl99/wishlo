import '../../upload/domain/shop_link.dart';
import '../../search/domain/search_models.dart';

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

  /// "Wünsch ich mir": landet im Wunschprofil (getrennt vom Like).
  wish('wish'),
  owned('owned'),
  notInterested('not_interested');

  const Reaction(this.dbValue);
  final String dbValue;
}

/// Warum ein Video im Tab "Freunde" auftaucht.
enum FriendActivity {
  created,
  liked,
  wished,

  /// Nicht von der Person, aber passend zu ihren Likes, Wünschen und
  /// "Hab ich schon" – mit kurzem Grund ([FeedItem.friendReason]).
  suggested;

  static FriendActivity? fromDb(String? v) => switch (v) {
    'created' => created,
    'liked' => liked,
    'wished' => wished,
    'suggested' => suggested,
    _ => null,
  };
}

/// Im Tab "Freunde" mit gewähltem Freund: seine Wünsche oder was ihm
/// gefallen könnte (Likes und Vorschläge).
enum FriendFeedMode {
  wishes('wishes'),
  mightLike('might_like');

  const FriendFeedMode(this.dbValue);
  final String dbValue;

  bool matches(FriendActivity? a) => switch (this) {
    wishes => a == FriendActivity.wished,
    mightLike => a == FriendActivity.liked || a == FriendActivity.suggested,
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
    this.images = const [],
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
    this.wished = false,
    this.owned = false,
    this.saved = false,
    this.earmarked = false,
    this.friendProfileId,
    this.friendName,
    this.friendActivity,
    this.priceMerchant,
    this.priceFetchedAt,
    this.priceIsToday = false,
    this.priceBand,
    this.kind = VideoKind.wishlo,
    this.brand,
    this.discountCode,
    this.friendReason,
  });

  final String videoId;
  final String? playbackId;

  /// Bilder eines Foto-Beitrags (zum Durchwischen); leer bei Videos.
  final List<String> images;

  bool get isPhotoPost => images.isNotEmpty;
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
  final bool wished;
  final bool owned;
  final bool saved;
  final bool earmarked;
  final String? friendProfileId;
  final String? friendName;
  final FriendActivity? friendActivity;

  /// Shop mit dem niedrigsten aktuellen Preis der Links dieses Videos.
  final String? priceMerchant;

  /// Stand des Preises; null = kein aktueller Preis (nie ein alter).
  final DateTime? priceFetchedAt;
  final bool priceIsToday;

  /// Preisband für den Budget-Filter (lt_25, r25_50, r50_100, gte_100).
  final String? priceBand;
  final VideoKind kind;
  final String? brand;
  final String? discountCode;

  /// Warum ein Vorschlag zur Person passt (nur bei [FriendActivity.suggested]).
  final FitReason? friendReason;

  factory FeedItem.fromJson(Map<String, dynamic> json) {
    final durationMs = json['duration_ms'] as int?;
    return FeedItem(
      videoId: json['video_id'] as String,
      playbackId: json['playback_id'] as String?,
      images: [
        for (final u in json['image_urls'] as List<dynamic>? ?? const [])
          u as String,
      ],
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
      wished: json['wished'] as bool? ?? false,
      owned: json['owned'] as bool? ?? false,
      saved: json['saved'] as bool? ?? false,
      earmarked: json['earmarked'] as bool? ?? false,
      friendProfileId: json['friend_profile_id'] as String?,
      friendName: json['friend_name'] as String?,
      friendActivity: FriendActivity.fromDb(json['friend_activity'] as String?),
      priceMerchant: json['price_merchant'] as String?,
      priceFetchedAt: json['price_fetched_at'] == null
          ? null
          : DateTime.parse(json['price_fetched_at'] as String),
      priceIsToday: json['price_is_today'] as bool? ?? false,
      priceBand: json['price_band'] as String?,
      kind: VideoKind.fromDb(json['kind'] as String?),
      brand: json['brand'] as String?,
      discountCode: json['discount_code'] as String?,
      friendReason: json['friend_reason'] == null
          ? null
          : FitReason.fromJson(json['friend_reason'] as Map<String, dynamic>),
    );
  }

  FeedItem copyWith({
    bool? liked,
    bool? wished,
    bool? owned,
    bool? saved,
    bool? earmarked,
    int? likeCount,
    int? commentCount,
  }) => FeedItem(
    videoId: videoId,
    playbackId: playbackId,
    images: images,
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
    wished: wished ?? this.wished,
    owned: owned ?? this.owned,
    saved: saved ?? this.saved,
    earmarked: earmarked ?? this.earmarked,
    friendProfileId: friendProfileId,
    friendName: friendName,
    friendActivity: friendActivity,
    priceMerchant: priceMerchant,
    priceFetchedAt: priceFetchedAt,
    priceIsToday: priceIsToday,
    priceBand: priceBand,
    kind: kind,
    brand: brand,
    discountCode: discountCode,
    friendReason: friendReason,
  );

  /// Zustand nach dem Setzen einer Reaktion. Like steht für sich;
  /// "Wünsch ich mir" und "Hab ich schon" schließen sich aus;
  /// "Nicht mein Ding" nimmt Like und Wunsch zurück.
  FeedItem withReaction(Reaction reaction, {required bool on}) {
    final wasLiked = liked;
    final nowLiked = switch (reaction) {
      Reaction.like => on,
      Reaction.notInterested => on ? false : liked,
      _ => liked,
    };
    final nowWished = switch (reaction) {
      Reaction.wish => on,
      Reaction.owned || Reaction.notInterested => on ? false : wished,
      _ => wished,
    };
    final nowOwned = switch (reaction) {
      Reaction.owned => on,
      Reaction.wish => on ? false : owned,
      _ => owned,
    };
    final delta = (nowLiked ? 1 : 0) - (wasLiked ? 1 : 0);
    return copyWith(
      liked: nowLiked,
      wished: nowWished,
      owned: nowOwned,
      likeCount: (likeCount + delta).clamp(0, 1 << 31),
    );
  }
}

/// Ein Angebot aus dem Preisvergleich (Beträge in Cent).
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

enum ReportReason {
  // nur bei Videos (Qualitätskontrolle)
  misleading('misleading', videoOnly: true),
  undisclosedAd('undisclosed_ad', videoOnly: true),
  // überall
  spam('spam'),
  offensive('offensive'),
  inappropriate('inappropriate'),
  dangerous('dangerous'),
  other('other');

  const ReportReason(this.dbValue, {this.videoOnly = false});
  final String dbValue;
  final bool videoOnly;
}

/// Meldung eines Videos: Grund und optionale Beschreibung (max. 500 Zeichen).
typedef VideoReport = ({ReportReason reason, String? details});
