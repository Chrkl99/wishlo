import '../../profile/domain/age_group.dart';
import '../../profile/domain/birthday.dart';
import '../../upload/domain/tagging.dart';

/// Reservierungsstatus aus Sicht des Betrachters. Der Inhaber eines
/// Hauptprofils bekommt nie einen Status (Überraschung).
enum WishStatus {
  free,
  reserved,
  reservedByMe,

  /// Eine Geschenkgruppe sammelt dafür.
  group;

  static WishStatus? fromDb(String? v) => switch (v) {
    'free' => free,
    'reserved' => reserved,
    'reserved_by_me' => reservedByMe,
    'group' => group,
    _ => null,
  };
}

Occasion? occasionFromDb(String? v) {
  for (final o in Occasion.values) {
    if (o.dbValue == v) return o;
  }
  return null; // 'any' oder unbekannt = egal
}

PriceRange? priceRangeFromDb(String? v) {
  for (final r in PriceRange.values) {
    if (r.dbValue == v) return r;
  }
  return null;
}

/// Woher man von einem Wunsch weiß (Profile ohne App).
enum WishSource {
  /// Die Person hat es selbst gesagt.
  said,

  /// Selbst mitbekommen.
  noticed,

  /// Jemand anderes hat es erzählt (Name in [Wish.sourceName]).
  other;

  String get dbValue => name;

  static WishSource? fromDb(String? v) => switch (v) {
    'said' => said,
    'noticed' => noticed,
    'other' => other,
    _ => null,
  };
}

/// Ein Wunsch auf einer Liste.
class Wish {
  const Wish({
    required this.itemId,
    required this.productId,
    required this.title,
    required this.createdAt,
    this.brand,
    this.imageUrl,
    this.categorySlug,
    this.priceFromCents,
    this.currency = 'EUR',
    this.priority = 0,
    this.note,
    this.occasion,
    this.hidden = false,
    this.sortOrder = 0,
    this.status,
    this.reservedByName,
    this.group,
    this.isCustom = false,
    this.source,
    this.sourceName,
    this.addedByName,
    this.addedByMe = false,
  });

  final String itemId;

  /// Woher der Wunsch stammt; nur für Verwalter sichtbar.
  final WishSource? source;

  /// Name bei [WishSource.other] ("Sybille").
  final String? sourceName;

  /// Wer ihn eingetragen hat (nur für Verwalter).
  final String? addedByName;
  final bool addedByMe;

  /// Frei eingetragener Wunsch ohne Katalog-Produkt.
  final bool isCustom;
  final String productId;
  final String title;
  final String? brand;
  final String? imageUrl;
  final String? categorySlug;
  final int? priceFromCents;
  final String currency;

  /// 2 = "wünsche ich mir sehr".
  final int priority;
  final String? note;

  /// null = Anlass egal.
  final Occasion? occasion;
  final bool hidden;
  final int sortOrder;
  final DateTime createdAt;
  final WishStatus? status;
  final String? reservedByName;

  /// Gruppe, die für diesen Wunsch sammelt (nur bei [WishStatus.group]).
  final WishGroup? group;

  bool get isTopWish => priority >= 2;

  factory Wish.fromJson(Map<String, dynamic> json) => Wish(
    itemId: json['item_id'] as String,
    productId: json['product_id'] as String,
    title: json['title'] as String,
    brand: json['brand'] as String?,
    imageUrl: json['image_url'] as String?,
    categorySlug: json['category_slug'] as String?,
    priceFromCents: json['price_from_cents'] as int?,
    currency: json['currency'] as String? ?? 'EUR',
    priority: json['priority'] as int? ?? 0,
    note: json['note'] as String?,
    occasion: occasionFromDb(json['occasion'] as String?),
    hidden: json['hidden'] as bool? ?? false,
    sortOrder: json['sort_order'] as int? ?? 0,
    createdAt: DateTime.parse(json['created_at'] as String),
    status: WishStatus.fromDb(json['status'] as String?),
    reservedByName: json['reserved_by_name'] as String?,
    group: json['group_id'] == null
        ? null
        : WishGroup(
            id: json['group_id'] as String,
            collectedCents: json['group_collected_cents'] as int? ?? 0,
            targetCents: json['group_target_cents'] as int?,
            isMember: json['group_is_member'] as bool? ?? false,
          ),
    isCustom: json['is_custom'] as bool? ?? false,
    source: WishSource.fromDb(json['source'] as String?),
    sourceName: json['source_name'] as String?,
    addedByName: json['added_by_name'] as String?,
    addedByMe: json['added_by_me'] as bool? ?? false,
  );

  static const _keep = Object();

  Wish copyWith({
    int? priority,
    Object? note = _keep,
    Object? occasion = _keep,
    bool? hidden,
    int? sortOrder,
    Object? status = _keep,
    Object? reservedByName = _keep,
    Object? source = _keep,
    Object? sourceName = _keep,
  }) => Wish(
    itemId: itemId,
    productId: productId,
    title: title,
    brand: brand,
    imageUrl: imageUrl,
    categorySlug: categorySlug,
    priceFromCents: priceFromCents,
    currency: currency,
    priority: priority ?? this.priority,
    note: identical(note, _keep) ? this.note : note as String?,
    occasion: identical(occasion, _keep)
        ? this.occasion
        : occasion as Occasion?,
    hidden: hidden ?? this.hidden,
    sortOrder: sortOrder ?? this.sortOrder,
    createdAt: createdAt,
    status: identical(status, _keep) ? this.status : status as WishStatus?,
    reservedByName: identical(reservedByName, _keep)
        ? this.reservedByName
        : reservedByName as String?,
    group: group,
    isCustom: isCustom,
    source: identical(source, _keep) ? this.source : source as WishSource?,
    sourceName: identical(sourceName, _keep)
        ? this.sourceName
        : sourceName as String?,
    addedByName: addedByName,
    addedByMe: addedByMe,
  );
}

/// Kurzinfo zur Geschenkgruppe an einem Wunsch.
class WishGroup {
  const WishGroup({
    required this.id,
    required this.collectedCents,
    this.targetCents,
    this.isMember = false,
  });

  final String id;
  final int collectedCents;
  final int? targetCents;
  final bool isMember;

  double get progress => targetCents == null || targetCents! <= 0
      ? 0
      : (collectedCents / targetCents!).clamp(0, 1).toDouble();

  static WishGroup? fromJson(Object? j) => j is Map
      ? WishGroup(
          id: j['id'] as String,
          collectedCents: j['collected_cents'] as int? ?? 0,
          targetCents: j['target_cents'] as int?,
          isMember: j['is_member'] as bool? ?? false,
        )
      : null;
}

/// Filter der Besucheransicht.
class WishFilter {
  const WishFilter({this.priceRange, this.categorySlug, this.occasion});

  final PriceRange? priceRange;
  final String? categorySlug;
  final Occasion? occasion;

  bool get isEmpty =>
      priceRange == null && categorySlug == null && occasion == null;

  Map<String, Object?> toParams() => {
    'p_price_range': priceRange?.dbValue,
    'p_category': categorySlug,
    'p_occasion': occasion?.dbValue,
  };

  @override
  bool operator ==(Object other) =>
      other is WishFilter &&
      other.priceRange == priceRange &&
      other.categorySlug == categorySlug &&
      other.occasion == occasion;

  @override
  int get hashCode => Object.hash(priceRange, categorySlug, occasion);
}

enum WishlistKind { standard, custom }

/// Mit wem eine Liste gemeinsam gehört (Hochzeit, gemeinsamer Geburtstag).
class ListPartner {
  const ListPartner({
    required this.profileId,
    required this.name,
    this.avatarPreset,
  });

  final String profileId;
  final String name;
  final String? avatarPreset;
}

/// Eine Liste eines Profils (Standardliste "Wünsche" oder eigene Liste).
class Wishlist {
  const Wishlist({
    required this.id,
    required this.kind,
    this.title,
    this.occasion,
    this.budgetCents,
    this.itemCount = 0,
    this.shareToken,
    this.shareExpiresAt,
    this.eventDate,
    this.partners = const [],
  });

  final String id;
  final WishlistKind kind;

  /// Eigener Anlass zur Liste, z. B. Hochzeit am 12.06.2027 (einmalig).
  final DateTime? eventDate;

  /// Gemeinsame Liste: erscheint auch im Profil dieser Personen.
  final List<ListPartner> partners;

  /// null bei der Standardliste (Anzeigename kommt aus i18n).
  final String? title;
  final Occasion? occasion;
  final int? budgetCents;
  final int itemCount;

  /// Nur für Inhaber/Eltern.
  final String? shareToken;
  final DateTime? shareExpiresAt;

  bool get isDefault => kind == WishlistKind.standard;

  bool isShared(DateTime now) =>
      shareToken != null &&
      (shareExpiresAt == null || shareExpiresAt!.isAfter(now));

  factory Wishlist.fromJson(Map<String, dynamic> json) => Wishlist(
    id: json['id'] as String,
    kind: json['kind'] == 'default'
        ? WishlistKind.standard
        : WishlistKind.custom,
    title: json['title'] as String?,
    occasion: occasionFromDb(json['occasion'] as String?),
    budgetCents: json['budget_cents'] as int?,
    itemCount: json['item_count'] as int? ?? 0,
    shareToken: json['share_token'] as String?,
    shareExpiresAt: json['share_expires_at'] == null
        ? null
        : DateTime.parse(json['share_expires_at'] as String),
    eventDate: json['event_date'] == null
        ? null
        : DateTime.parse(json['event_date'] as String),
    partners: [
      for (final p in (json['partners'] as List<dynamic>? ?? const []))
        ListPartner(
          profileId: (p as Map<String, dynamic>)['profile_id'] as String,
          name: p['name'] as String? ?? '',
          avatarPreset: p['avatar_preset'] as String?,
        ),
    ],
  );
}

/// Link für die Web-Ansicht einer geteilten Liste.
Uri shareLink(String baseUrl, String token) =>
    Uri.parse('${baseUrl.replaceFirst(RegExp(r'/+$'), '')}/l/$token');

/// Kopf eines (eigenen oder fremden) Wunschprofils.
class ProfileOverview {
  const ProfileOverview({
    required this.id,
    required this.name,
    required this.isChild,
    this.handle,
    this.bio,
    this.avatarUrl,
    this.avatarPreset,
    this.birthday,
    this.ageGroup,
    this.isManager = false,
    this.isMe = false,
    this.isFriend = false,
    this.wishCount = 0,
    this.views30d,
    this.friendCount = 0,
    this.followerCount = 0,
    this.followingCount = 0,
    this.isFollowing = false,
    this.isPublic = false,
    this.isContact = false,
    this.managerNames = const [],
  });

  final String id;
  final String name;
  final bool isChild;
  final String? handle;
  final String? bio;
  final String? avatarUrl;
  final String? avatarPreset;
  final Birthday? birthday;
  final AgeGroup? ageGroup;
  final bool isManager;
  final bool isMe;
  final bool isFriend;
  final int wishCount;

  /// Nur für Inhaber/Eltern: Aufrufe der letzten 30 Tage.
  final int? views30d;

  final int friendCount;
  final int followerCount;
  final int followingCount;

  /// Ich folge diesem Profil.
  final bool isFollowing;

  /// Öffentliche Profile kann jeder sehen und ihnen folgen (nie Kinder).
  final bool isPublic;

  /// Profil ohne App (z. B. Mama), gepflegt von [managerNames].
  final bool isContact;
  final List<String> managerNames;

  ProfileOverview copyWith({
    int? followerCount,
    int? followingCount,
    bool? isFollowing,
    bool? isPublic,
  }) => ProfileOverview(
    id: id,
    name: name,
    isChild: isChild,
    handle: handle,
    bio: bio,
    avatarUrl: avatarUrl,
    avatarPreset: avatarPreset,
    birthday: birthday,
    ageGroup: ageGroup,
    isManager: isManager,
    isMe: isMe,
    isFriend: isFriend,
    wishCount: wishCount,
    views30d: views30d,
    friendCount: friendCount,
    followerCount: followerCount ?? this.followerCount,
    followingCount: followingCount ?? this.followingCount,
    isFollowing: isFollowing ?? this.isFollowing,
    isPublic: !isChild && (isPublic ?? this.isPublic),
    isContact: isContact,
    managerNames: managerNames,
  );

  factory ProfileOverview.fromJson(Map<String, dynamic> json) {
    final day = json['birth_day'] as int?;
    final month = json['birth_month'] as int?;
    return ProfileOverview(
      id: json['id'] as String,
      name: json['name'] as String,
      isChild: json['type'] == 'child',
      handle: json['handle'] as String?,
      bio: json['bio'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      avatarPreset: json['avatar_preset'] as String?,
      birthday: day != null && month != null
          ? Birthday(day: day, month: month)
          : null,
      ageGroup: AgeGroup.fromDb(json['age_group'] as String?),
      isManager: json['is_manager'] as bool? ?? false,
      isMe: json['is_me'] as bool? ?? false,
      isFriend: json['is_friend'] as bool? ?? false,
      wishCount: json['wish_count'] as int? ?? 0,
      views30d: json['views_30d'] as int?,
      friendCount: json['friend_count'] as int? ?? 0,
      followerCount: json['follower_count'] as int? ?? 0,
      followingCount: json['following_count'] as int? ?? 0,
      isFollowing: json['is_following'] as bool? ?? false,
      isPublic: json['visibility'] == 'public' && json['type'] == 'main',
      isContact: json['type'] == 'contact',
      managerNames: [
        for (final n in json['manager_names'] as List<dynamic>? ?? const [])
          n as String,
      ],
    );
  }
}

/// "Hab ich schon".
class OwnedProduct {
  const OwnedProduct({
    required this.productId,
    required this.title,
    this.brand,
    this.imageUrl,
    this.categorySlug,
    this.satisfaction,
    this.comment,
  });

  final String productId;
  final String title;
  final String? brand;
  final String? imageUrl;
  final String? categorySlug;

  /// Sterne 1–5 als Text ("1"…"5"), alte Werte happy/okay/unhappy oder null.
  final String? satisfaction;

  /// Ein kurzer Satz dazu ("Super leise, nutze ich jeden Tag").
  final String? comment;

  factory OwnedProduct.fromJson(Map<String, dynamic> json) => OwnedProduct(
    productId: json['product_id'] as String,
    title: json['title'] as String,
    brand: json['brand'] as String?,
    imageUrl: json['image_url'] as String?,
    categorySlug: json['category_slug'] as String?,
    satisfaction: json['satisfaction'] as String?,
    comment: json['comment'] as String?,
  );
}

/// Gespeichertes Video (nur für mich sichtbar).
class SavedVideo {
  const SavedVideo({
    required this.videoId,
    required this.productTitle,
    this.folderId,
    this.thumbnailUrl,
    this.caption,
    this.productImageUrl,
  });

  final String videoId;
  final String productTitle;
  final String? folderId;
  final String? thumbnailUrl;
  final String? caption;
  final String? productImageUrl;

  factory SavedVideo.fromJson(Map<String, dynamic> json) {
    final video = json['videos'] as Map<String, dynamic>? ?? const {};
    final product = video['products'] as Map<String, dynamic>? ?? const {};
    return SavedVideo(
      videoId: json['video_id'] as String,
      folderId: json['folder_id'] as String?,
      thumbnailUrl: video['thumbnail_url'] as String?,
      caption: video['caption'] as String?,
      productTitle: product['title'] as String? ?? '',
      productImageUrl: product['image_url'] as String?,
    );
  }
}

/// Liste, die per Teilen-Link geöffnet wurde (in der App immer angemeldet,
/// also mit allen Details).
class SharedWishlist {
  const SharedWishlist({
    required this.listId,
    required this.ownerName,
    required this.isChild,
    required this.items,
    this.title,
    this.occasion,
    this.budgetCents,
    this.avatarUrl,
    this.avatarPreset,
    this.birthday,
    this.canReserve = false,
  });

  final String listId;

  /// null = Standardliste ("Wünsche").
  final String? title;
  final Occasion? occasion;
  final int? budgetCents;
  final String ownerName;
  final String? avatarUrl;
  final String? avatarPreset;
  final Birthday? birthday;
  final bool isChild;

  /// false, wenn ich die Liste selbst verwalte (eigene oder die meines Kindes).
  final bool canReserve;
  final List<Wish> items;

  SharedWishlist withItems(List<Wish> items) => SharedWishlist(
    listId: listId,
    title: title,
    occasion: occasion,
    budgetCents: budgetCents,
    ownerName: ownerName,
    avatarUrl: avatarUrl,
    avatarPreset: avatarPreset,
    birthday: birthday,
    isChild: isChild,
    canReserve: canReserve,
    items: items,
  );

  factory SharedWishlist.fromJson(Map<String, dynamic> json) {
    final list = json['wishlist'] as Map<String, dynamic>;
    final profile = json['profile'] as Map<String, dynamic>;
    final day = profile['birth_day'] as int?;
    final month = profile['birth_month'] as int?;
    return SharedWishlist(
      listId: list['id'] as String,
      title: list['title'] as String?,
      occasion: occasionFromDb(list['occasion'] as String?),
      budgetCents: list['budget_cents'] as int?,
      ownerName: profile['name'] as String,
      avatarUrl: profile['avatar_url'] as String?,
      avatarPreset: profile['avatar_preset'] as String?,
      birthday: day != null && month != null
          ? Birthday(day: day, month: month)
          : null,
      isChild: profile['type'] == 'child',
      canReserve: json['can_reserve'] as bool? ?? false,
      items: [
        for (final raw in json['items'] as List? ?? const [])
          _sharedItem(raw as Map<String, dynamic>),
      ],
    );
  }

  static Wish _sharedItem(Map<String, dynamic> json) {
    final product = json['product'] as Map<String, dynamic>;
    return Wish(
      itemId: json['id'] as String,
      productId: product['id'] as String,
      title: product['title'] as String,
      brand: product['brand'] as String?,
      imageUrl: product['image_url'] as String?,
      categorySlug: product['category_slug'] as String?,
      priceFromCents: json['price_from_cents'] as int?,
      currency: json['currency'] as String? ?? 'EUR',
      priority: json['priority'] as int? ?? 0,
      note: json['note'] as String?,
      occasion: occasionFromDb(json['occasion'] as String?),
      createdAt: json['created_at'] == null
          ? DateTime.fromMillisecondsSinceEpoch(0)
          : DateTime.parse(json['created_at'] as String),
      status: WishStatus.fromDb(json['status'] as String?),
      reservedByName: json['reserved_by_name'] as String?,
      group: WishGroup.fromJson(json['group']),
    );
  }
}
