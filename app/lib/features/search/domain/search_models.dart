/// Treffer, Produktseite, Einschätzung und Vormerkungen.
/// Alle Beträge in Cent.
library;

/// Person in der Suche (Freunde, öffentliche Profile, eigene Kinder).
class PersonHit {
  const PersonHit({
    required this.profileId,
    required this.name,
    required this.relation,
    this.isChild = false,
    this.handle,
    this.avatarUrl,
    this.avatarPreset,
  });

  factory PersonHit.fromJson(Map<String, dynamic> j) => PersonHit(
    profileId: j['profile_id'] as String,
    name: j['name'] as String,
    isChild: j['type'] == 'child',
    handle: j['handle'] as String?,
    avatarUrl: j['avatar_url'] as String?,
    avatarPreset: j['avatar_preset'] as String?,
    relation: PersonRelation.fromDb(j['relation'] as String?),
  );

  final String profileId;
  final String name;
  final bool isChild;
  final String? handle;
  final String? avatarUrl;
  final String? avatarPreset;
  final PersonRelation relation;
}

enum PersonRelation {
  friend,
  ownChild,
  outgoing,
  incoming,
  none;

  static PersonRelation fromDb(String? v) => switch (v) {
    'friend' => friend,
    'own_child' => ownChild,
    'outgoing' => outgoing,
    'incoming' => incoming,
    _ => none,
  };
}

/// Produkt in der Suche.
class GiftHit {
  const GiftHit({
    required this.productId,
    required this.title,
    this.brand,
    this.imageUrl,
    this.categorySlug,
    this.priceFromCents,
    this.currency = 'EUR',
    this.videoCount = 0,
    this.thumbnailUrl,
  });

  factory GiftHit.fromJson(Map<String, dynamic> j) => GiftHit(
    productId: j['product_id'] as String,
    title: j['title'] as String,
    brand: j['brand'] as String?,
    imageUrl: j['image_url'] as String?,
    categorySlug: j['category_slug'] as String?,
    priceFromCents: j['price_from_cents'] as int?,
    currency: j['currency'] as String? ?? 'EUR',
    videoCount: j['video_count'] as int? ?? 0,
    thumbnailUrl: j['thumbnail_url'] as String?,
  );

  final String productId;
  final String title;
  final String? brand;
  final String? imageUrl;
  final String? categorySlug;
  final int? priceFromCents;
  final String currency;
  final int videoCount;
  final String? thumbnailUrl;
}

/// Video in der Suche bzw. auf der Produktseite.
class VideoHit {
  const VideoHit({
    required this.videoId,
    this.playbackId,
    this.thumbnailUrl,
    this.caption,
    this.creatorName,
    this.creatorHandle,
    this.productId,
    this.productTitle,
    this.priceFromCents,
    this.currency = 'EUR',
    this.likeCount = 0,
  });

  factory VideoHit.fromJson(Map<String, dynamic> j) => VideoHit(
    videoId: j['video_id'] as String,
    playbackId: j['playback_id'] as String?,
    thumbnailUrl: j['thumbnail_url'] as String?,
    caption: j['caption'] as String?,
    creatorName: j['creator_name'] as String?,
    creatorHandle: j['creator_handle'] as String?,
    productId: j['product_id'] as String?,
    productTitle: j['product_title'] as String?,
    priceFromCents: j['price_from_cents'] as int?,
    currency: j['currency'] as String? ?? 'EUR',
    likeCount: j['like_count'] as int? ?? 0,
  );

  final String videoId;
  final String? playbackId;
  final String? thumbnailUrl;
  final String? caption;
  final String? creatorName;
  final String? creatorHandle;
  final String? productId;
  final String? productTitle;
  final int? priceFromCents;
  final String currency;
  final int likeCount;
}

/// Bewertung von etwas, das jemand schon hat: 1 bis 5 Sterne.
enum Satisfaction {
  one(1),
  two(2),
  three(3),
  four(4),
  five(5);

  const Satisfaction(this.stars);
  final int stars;

  // Frühere Dreistufen-Werte, damit bestehende Daten lesbar bleiben.
  static const happy = five;
  static const okay = three;
  static const unhappy = one;

  bool get isPositive => stars >= 4;
  bool get isNegative => stars <= 2;

  /// Gespeichert als '1'…'5'. Alte Werte (happy/okay/unhappy) werden
  /// auf 5/3/1 Sterne abgebildet.
  String get dbValue => '$stars';

  static Satisfaction? fromStars(int? n) =>
      n == null || n < 1 || n > 5 ? null : values[n - 1];

  static Satisfaction? fromDb(String? v) => switch (v) {
    null => null,
    'happy' => five,
    'okay' => three,
    'unhappy' => one,
    _ => fromStars(int.tryParse(v)),
  };
}

/// Rückmeldung nach "Hab ich schon": Zufriedenheit und ein kurzer Satz.
class OwnedFeedback {
  const OwnedFeedback({this.rating, this.comment});

  final Satisfaction? rating;
  final String? comment;

  /// Negativ = "nicht zufrieden" oder ein Satz, der klar negativ klingt.
  /// Solche Rückmeldungen senken im Feed und bei Vorschlägen das Gewicht
  /// ähnlicher Produkte (gleiche Kategorie, gleiche Marke).
  bool get isNegative =>
      (rating?.isNegative ?? false) ||
      (!(rating?.isPositive ?? false) && looksNegative(comment));
}

/// Grobe Einschätzung eines kurzen Satzes (Deutsch/Englisch). Bewusst
/// einfach; das Backend kann das später genauer machen.
bool looksNegative(String? text) {
  if (text == null) return false;
  final t = ' ${text.toLowerCase()} ';
  const words = [
    'schlecht', 'kaputt', 'enttäusch', 'nervt', 'nervig', 'billig', //
    'zu laut', 'zu klein', 'zu groß', 'zu schwer', 'unbequem', 'bereue', //
    'nie wieder', 'nicht gut', 'nicht so gut', 'nicht empfehl', 'mies', //
    'schrott', 'murks', 'geht nicht', 'funktioniert nicht', 'liegt nur', //
    'benutze ich nie', 'nutze ich nie', 'staubt', 'rausgeschmissen', //
    'zurückgeschickt', 'bad', 'broken', 'disappoint', 'waste', 'never use',
  ];
  return words.any(t.contains);
}

/// Bewertung eines Besitzers auf der Produktseite.
class ProductReview {
  const ProductReview({
    required this.name,
    required this.rating,
    this.comment,
    this.avatarPreset,
    this.isFriend = false,
    this.createdAt,
  });

  factory ProductReview.fromJson(Map<String, dynamic> j) => ProductReview(
    name: j['name'] as String? ?? '',
    rating: Satisfaction.fromDb(j['rating']?.toString()) ?? Satisfaction.three,
    comment: j['comment'] as String?,
    avatarPreset: j['avatar_preset'] as String?,
    isFriend: j['is_friend'] as bool? ?? false,
    createdAt: DateTime.tryParse(j['created_at'] as String? ?? ''),
  );

  final String name;
  final Satisfaction rating;
  final String? comment;
  final String? avatarPreset;
  final bool isFriend;
  final DateTime? createdAt;
}

/// Anonym gezählte Sterne der Besitzer (erst ab 3 Bewertungen).
class SatisfactionSummary {
  /// `counts[0]` = Anzahl 1 Stern … `counts[4]` = Anzahl 5 Sterne.
  const SatisfactionSummary(this.counts);

  final List<int> counts;

  int count(int stars) => counts[stars - 1];
  int get total => counts.fold(0, (a, b) => a + b);

  /// Durchschnitt 1,0–5,0 (0, wenn keine Bewertung).
  double get average {
    if (total == 0) return 0;
    var sum = 0;
    for (var i = 0; i < 5; i++) {
      sum += counts[i] * (i + 1);
    }
    return sum / total;
  }
}

class ProductPage {
  const ProductPage({
    required this.id,
    required this.title,
    this.brand,
    this.imageUrl,
    this.categorySlug,
    this.priceFromCents,
    this.currency = 'EUR',
    this.liked = false,
    this.owned = false,
    this.mySatisfaction,
    this.earmarked = false,
    this.satisfaction,
    this.videos = const [],
    this.reviews = const [],
    this.myComment,
  });

  factory ProductPage.fromJson(Map<String, dynamic> j) {
    final s = j['satisfaction'] as Map<String, dynamic>?;
    return ProductPage(
      id: j['id'] as String,
      title: j['title'] as String,
      brand: j['brand'] as String?,
      imageUrl: j['image_url'] as String?,
      categorySlug: j['category_slug'] as String?,
      priceFromCents: j['price_from_cents'] as int?,
      currency: j['currency'] as String? ?? 'EUR',
      liked: j['liked'] as bool? ?? false,
      owned: j['owned'] as bool? ?? false,
      mySatisfaction: Satisfaction.fromDb(j['my_satisfaction'] as String?),
      earmarked: j['earmarked'] as bool? ?? false,
      satisfaction: s == null
          ? null
          : s['stars'] is List
          ? SatisfactionSummary([
              for (final n in (s['stars'] as List).take(5)) n as int? ?? 0,
            ])
          : SatisfactionSummary([
              s['unhappy'] as int? ?? 0,
              0,
              s['okay'] as int? ?? 0,
              0,
              s['happy'] as int? ?? 0,
            ]),
      videos: [
        for (final v in (j['videos'] as List<dynamic>? ?? const []))
          VideoHit.fromJson(v as Map<String, dynamic>),
      ],
      reviews: [
        for (final r in (j['reviews'] as List<dynamic>? ?? const []))
          ProductReview.fromJson(r as Map<String, dynamic>),
      ],
      myComment: j['my_comment'] as String?,
    );
  }

  final String id;
  final String title;
  final String? brand;
  final String? imageUrl;
  final String? categorySlug;
  final int? priceFromCents;
  final String currency;
  final bool liked;
  final bool owned;
  final Satisfaction? mySatisfaction;
  final bool earmarked;
  final SatisfactionSummary? satisfaction;
  final List<VideoHit> videos;

  /// Bewertungen der Besitzer, Freunde zuerst.
  final List<ProductReview> reviews;

  /// Mein Satz zu "Hab ich schon".
  final String? myComment;

  ProductPage copyWith({
    bool? liked,
    bool? owned,
    Satisfaction? mySatisfaction,
    bool clearSatisfaction = false,
    bool? earmarked,
    String? myComment,
  }) => ProductPage(
    id: id,
    title: title,
    brand: brand,
    imageUrl: imageUrl,
    categorySlug: categorySlug,
    priceFromCents: priceFromCents,
    currency: currency,
    liked: liked ?? this.liked,
    owned: owned ?? this.owned,
    mySatisfaction: clearSatisfaction
        ? null
        : (mySatisfaction ?? this.mySatisfaction),
    earmarked: earmarked ?? this.earmarked,
    satisfaction: satisfaction,
    videos: videos,
    reviews: reviews,
    myComment: clearSatisfaction ? null : (myComment ?? this.myComment),
  );
}

/// Einschätzung "Könnte das passen?" (berechnet im Backend).
enum FitVerdict {
  wished,
  owned,
  good,
  maybe,
  unlikely,
  unknown,

  /// Profil ohne App ohne (ausreichenden) Steckbrief.
  needsTraits,

  /// Profil ohne App: Leute mit gleichem Steckbrief wünschen es sich nicht.
  noMatch;

  /// Aus dem Steckbrief statt aus Likes (Profile ohne App).
  bool get fromTraits => this == needsTraits || this == noMatch;

  static FitVerdict fromDb(String? v) => switch (v) {
    'needs_traits' => needsTraits,
    'no_match' => noMatch,
    _ => values.firstWhere((e) => e.name == v, orElse: () => unknown),
  };
}

class FitReason {
  const FitReason({
    required this.code,
    this.category,
    this.count,
    this.brand,
    this.percent,
  });

  factory FitReason.fromJson(Map<String, dynamic> j) => FitReason(
    code: j['code'] as String,
    category: j['category'] as String?,
    count: j['count'] as int?,
    brand: j['brand'] as String?,
    percent: j['percent'] as int?,
  );

  final String code;
  final String? category;
  final int? count;
  final String? brand;
  final int? percent;
}

class GiftFit {
  const GiftFit({
    required this.verdict,
    required this.name,
    this.reasons = const [],
  });

  factory GiftFit.fromJson(Map<String, dynamic> j) => GiftFit(
    verdict: FitVerdict.fromDb(j['verdict'] as String?),
    name: j['name'] as String? ?? '',
    reasons: [
      for (final r in (j['reasons'] as List<dynamic>? ?? const []))
        FitReason.fromJson(r as Map<String, dynamic>),
    ],
  );

  final FitVerdict verdict;
  final String name;
  final List<FitReason> reasons;
}

/// Eigene Vormerkung (für die Übersicht und im Profil einer Person).
class MyEarmark {
  const MyEarmark({
    required this.id,
    required this.productId,
    required this.productTitle,
    this.productBrand,
    this.productImageUrl,
    this.priceFromCents,
    this.currency = 'EUR',
    this.videoId,
    this.thumbnailUrl,
    this.forProfileId,
    this.forName,
    this.forAvatarUrl,
    this.forAvatarPreset,
  });

  factory MyEarmark.fromJson(Map<String, dynamic> j) => MyEarmark(
    id: j['id'] as String,
    productId: j['product_id'] as String,
    productTitle: j['product_title'] as String,
    productBrand: j['product_brand'] as String?,
    productImageUrl: j['product_image_url'] as String?,
    priceFromCents: j['price_from_cents'] as int?,
    currency: j['currency'] as String? ?? 'EUR',
    videoId: j['video_id'] as String?,
    thumbnailUrl: j['thumbnail_url'] as String?,
    forProfileId: j['for_profile_id'] as String?,
    forName: j['for_name'] as String?,
    forAvatarUrl: j['for_avatar_url'] as String?,
    forAvatarPreset: j['for_avatar_preset'] as String?,
  );

  final String id;
  final String productId;
  final String productTitle;
  final String? productBrand;
  final String? productImageUrl;
  final int? priceFromCents;
  final String currency;
  final String? videoId;
  final String? thumbnailUrl;
  final String? forProfileId;
  final String? forName;
  final String? forAvatarUrl;
  final String? forAvatarPreset;

  /// Nur ein Name ("Mama"), noch ohne Profil.
  bool get isLabelOnly => forProfileId == null;

  /// Gruppierung: Profil oder Name.
  String get groupKey => forProfileId ?? 'label:${forName ?? ''}';
}

/// Geschenkidee für jemanden, die nicht auf seiner Wunschliste steht.
/// Grundlage: seine Likes, Wünsche und was er hat und mag.
class GiftSuggestion {
  const GiftSuggestion({
    required this.gift,
    required this.verdict,
    this.reasons = const [],
  });

  final GiftHit gift;
  final FitVerdict verdict;
  final List<FitReason> reasons;
}

/// Nach dem Verschenken: "Hat es gefallen?" – an den Beschenkten (mit App)
/// oder an die Pfleger eines Profils ohne App.
class GiftFeedbackRequest {
  const GiftFeedbackRequest({
    required this.id,
    required this.productId,
    required this.productTitle,
    required this.recipientProfileId,
    required this.recipientName,
    this.productImageUrl,
    this.isMe = false,
    this.giverName,
    this.fromGroup = false,
  });

  factory GiftFeedbackRequest.fromJson(Map<String, dynamic> j) =>
      GiftFeedbackRequest(
        id: j['id'] as String,
        productId: j['product_id'] as String,
        productTitle: j['product_title'] as String,
        productImageUrl: j['product_image_url'] as String?,
        recipientProfileId: j['recipient_profile_id'] as String,
        recipientName: j['recipient_name'] as String,
        isMe: j['is_me'] as bool? ?? false,
        giverName: j['giver_name'] as String?,
        fromGroup: j['from_group'] as bool? ?? false,
      );

  final String id;
  final String productId;
  final String productTitle;
  final String? productImageUrl;
  final String recipientProfileId;
  final String recipientName;

  /// Ich selbst bin beschenkt worden (sonst: Profil ohne App, das ich pflege).
  final bool isMe;
  final String? giverName;

  /// Gemeinsames Geschenk einer Gruppe ([giverName] = Organisator).
  final bool fromGroup;
}
