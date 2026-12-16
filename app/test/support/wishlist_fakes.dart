import 'package:wishlo/core/errors/app_failure.dart';
import 'package:wishlo/features/upload/domain/my_video.dart';
import 'package:wishlo/features/upload/domain/tagging.dart';
import 'package:wishlo/features/wishlist/data/wishlist_repository.dart';
import 'package:wishlo/features/wishlist/domain/wish.dart';

Wish wish(
  String id, {
  String? title,
  int? price = 4999,
  int priority = 0,
  String category = 'kitchen',
  Occasion? occasion,
  WishStatus? status,
  String? reservedBy,
  bool hidden = false,
  String? note,
}) => Wish(
  itemId: 'i-$id',
  productId: 'prod-$id',
  title: title ?? 'Produkt $id',
  createdAt: DateTime(2026, 12, 1),
  priceFromCents: price,
  priority: priority,
  categorySlug: category,
  occasion: occasion,
  status: status,
  reservedByName: reservedBy,
  hidden: hidden,
  note: note,
);

/// Wunschlisten im Speicher; bildet die Regeln des Backends grob nach
/// (Filter, Reservieren, Standardliste löschen = Unlike).
class FakeWishlistRepository implements WishlistRepository {
  FakeWishlistRepository({
    Map<String, ProfileOverview>? overviews,
    Map<String, List<Wishlist>>? lists,
    Map<String, List<Wish>>? items,
    Map<String, List<OwnedProduct>>? owned,
    Map<String, List<SavedVideo>>? saved,
  }) : overviews = {...?overviews},
       listsByProfile = {
         for (final e in (lists ?? {}).entries) e.key: [...e.value],
       },
       itemsByList = {
         for (final e in (items ?? {}).entries) e.key: [...e.value],
       },
       ownedByProfile = {...?owned},
       savedByProfile = {
         for (final e in (saved ?? {}).entries) e.key: [...e.value],
       };

  final Map<String, ProfileOverview> overviews;
  final Map<String, List<Wishlist>> listsByProfile;
  final Map<String, List<Wish>> itemsByList;
  final Map<String, List<OwnedProduct>> ownedByProfile;
  final Map<String, List<SavedVideo>> savedByProfile;

  final reserved = <String>[];
  final cancelled = <String>[];
  final removed = <String>[];
  final reorders = <List<String>>[];
  final shares = <(String, DateTime?)>[];
  final revoked = <String>[];
  final updates = <Wish>[];
  Object? failReserve;
  var _listCounter = 0;

  @override
  Future<ProfileOverview> overview(String profileId) async =>
      overviews[profileId] ?? (throw const AppFailure.notFound());

  final follows = <(String, bool)>[];

  @override
  Future<void> setFollow(String profileId, {required bool on}) async {
    follows.add((profileId, on));
    final o = overviews[profileId];
    if (o == null || o.isFollowing == on) return;
    final d = on ? 1 : -1;
    overviews[profileId] = o.copyWith(
      isFollowing: on,
      followerCount: o.followerCount + d,
    );
    for (final e in overviews.entries.toList()) {
      if (e.value.isMe) {
        overviews[e.key] = e.value.copyWith(
          followingCount: e.value.followingCount + d,
        );
      }
    }
  }

  @override
  Future<List<Wishlist>> lists(String profileId) async => [
    for (final l in listsByProfile[profileId] ?? <Wishlist>[])
      Wishlist(
        id: l.id,
        kind: l.kind,
        title: l.title,
        occasion: l.occasion,
        budgetCents: l.budgetCents,
        itemCount: itemsByList[l.id]?.length ?? 0,
        shareToken: l.shareToken,
        shareExpiresAt: l.shareExpiresAt,
        eventDate: l.eventDate,
        partners: l.partners,
      ),
  ];

  @override
  Future<List<Wish>> items(
    String listId, {
    WishFilter filter = const WishFilter(),
  }) async => (itemsByList[listId] ?? const [])
      .where(
        (w) =>
            (filter.categorySlug == null ||
                w.categorySlug == filter.categorySlug) &&
            (filter.occasion == null ||
                w.occasion == null ||
                w.occasion == filter.occasion) &&
            (filter.priceRange == null ||
                PriceRange.forCents(w.priceFromCents) == filter.priceRange),
      )
      .toList();

  @override
  Future<List<OwnedProduct>> owned(String profileId) async =>
      ownedByProfile[profileId] ?? const [];

  @override
  Future<List<SavedVideo>> saved(String profileId) async => [
    ...?savedByProfile[profileId],
  ];

  @override
  Future<void> unsave(String profileId, String videoId) async =>
      savedByProfile[profileId]?.removeWhere((v) => v.videoId == videoId);

  final creatorVideosByProfile = <String, List<MyVideo>>{};

  @override
  Future<List<MyVideo>> creatorVideos(String profileId) async =>
      creatorVideosByProfile[profileId] ?? const [];

  void _replace(String itemId, Wish Function(Wish) f) {
    for (final list in itemsByList.values) {
      final i = list.indexWhere((w) => w.itemId == itemId);
      if (i >= 0) list[i] = f(list[i]);
    }
  }

  @override
  Future<void> updateWish(
    String itemId, {
    required int priority,
    required String? note,
    required Occasion? occasion,
    required bool hidden,
  }) async => _replace(itemId, (w) {
    final updated = w.copyWith(
      priority: priority,
      note: note,
      occasion: occasion,
      hidden: hidden,
    );
    updates.add(updated);
    return updated;
  });

  @override
  Future<void> removeWish(String itemId) async {
    removed.add(itemId);
    for (final list in itemsByList.values) {
      list.removeWhere((w) => w.itemId == itemId);
    }
  }

  @override
  Future<void> reorder(String listId, List<String> itemIds) async {
    reorders.add(itemIds);
    final list = itemsByList[listId]!;
    list.sort((a, b) => itemIds.indexOf(a.itemId) - itemIds.indexOf(b.itemId));
  }

  @override
  Future<String> createList(
    String profileId, {
    required String title,
    Occasion? occasion,
    int? budgetCents,
    DateTime? eventDate,
    List<ListPartner> partners = const [],
  }) async {
    final id = 'list-new-${++_listCounter}';
    final list = Wishlist(
      id: id,
      kind: WishlistKind.custom,
      title: title,
      occasion: occasion,
      budgetCents: budgetCents,
      eventDate: eventDate,
      partners: partners,
    );
    // Gemeinsame Liste: auch im Profil der Partner
    for (final owner in {profileId, ...partners.map((p) => p.profileId)}) {
      (listsByProfile[owner] ??= []).add(list);
    }
    itemsByList[id] = [];
    return id;
  }

  Wishlist? _list(String listId) {
    for (final lists in listsByProfile.values) {
      for (final l in lists) {
        if (l.id == listId) return l;
      }
    }
    return null;
  }

  void _swapList(String listId, Wishlist Function(Wishlist) f) {
    for (final lists in listsByProfile.values) {
      final i = lists.indexWhere((l) => l.id == listId);
      if (i >= 0) lists[i] = f(lists[i]);
    }
  }

  @override
  Future<void> updateList(
    String listId, {
    required String title,
    Occasion? occasion,
    int? budgetCents,
    DateTime? eventDate,
    List<ListPartner> partners = const [],
  }) async => _swapList(
    listId,
    (l) => Wishlist(
      id: l.id,
      kind: l.kind,
      title: title,
      occasion: occasion,
      budgetCents: budgetCents,
      shareToken: l.shareToken,
      shareExpiresAt: l.shareExpiresAt,
      eventDate: eventDate,
      partners: partners,
    ),
  );

  @override
  Future<void> deleteList(String listId) async {
    for (final lists in listsByProfile.values) {
      lists.removeWhere((l) => l.id == listId);
    }
    itemsByList.remove(listId);
  }

  var _customCounter = 0;

  @override
  Future<void> addCustomOwned(String profileId, {required String title}) async {
    final n = ++_customCounter;
    ownedByProfile[profileId] = [
      OwnedProduct(productId: 'custom-$n', title: title),
      ...?ownedByProfile[profileId],
    ];
  }

  @override
  Future<String> addCustomWish(
    String listId, {
    required String title,
    String? note,
    int? priceCents,
  }) async {
    final n = ++_customCounter;
    (itemsByList[listId] ??= []).insert(
      0,
      Wish(
        itemId: 'i-custom-$n',
        productId: 'custom-$n',
        title: title,
        note: note,
        priceFromCents: priceCents,
        createdAt: DateTime.now(),
        isCustom: true,
        addedByMe: true,
      ),
    );
    return 'i-custom-$n';
  }

  /// (itemId, Quelle, Name) – zum Prüfen in Tests.
  final sourceCalls = <(String, WishSource, String?)>[];

  @override
  Future<void> setWishSource(
    String itemId,
    WishSource source, {
    String? name,
  }) async {
    sourceCalls.add((itemId, source, name));
    _replace(
      itemId,
      (w) => w.copyWith(
        source: source,
        sourceName: source == WishSource.other ? name : null,
      ),
    );
  }

  @override
  Future<int> addToList(String listId, List<String> productIds) async {
    final target = itemsByList[listId]!;
    var n = 0;
    for (final pid in productIds) {
      if (target.any((w) => w.productId == pid)) continue;
      final source = itemsByList.values
          .expand((l) => l)
          .firstWhere((w) => w.productId == pid);
      target.add(
        Wish(
          itemId: '${source.itemId}-$listId',
          productId: pid,
          title: source.title,
          createdAt: source.createdAt,
          priceFromCents: source.priceFromCents,
          categorySlug: source.categorySlug,
          addedByMe: true,
        ),
      );
      n++;
    }
    return n;
  }

  /// token → Liste (für Links, die in der App geöffnet werden).
  final sharedLists = <String, SharedWishlist>{};
  final sharedReserved = <(String, String)>[];

  @override
  Future<SharedWishlist?> sharedList(String token) async {
    final l = sharedLists[token];
    if (l == null) return null;
    // aktueller Stand der Einträge (Reservierungen ändern sich)
    return l.withItems(itemsByList[l.listId] ?? l.items);
  }

  @override
  Future<void> reserveShared(String token, String itemId) async {
    if (failReserve != null) throw failReserve!;
    sharedReserved.add((token, itemId));
    _replace(itemId, (w) => w.copyWith(status: WishStatus.reservedByMe));
  }

  @override
  Future<void> reserve(String itemId) async {
    if (failReserve != null) throw failReserve!;
    reserved.add(itemId);
    _replace(itemId, (w) => w.copyWith(status: WishStatus.reservedByMe));
  }

  @override
  Future<void> cancelReservation(String itemId) async {
    cancelled.add(itemId);
    _replace(itemId, (w) => w.copyWith(status: WishStatus.free));
  }

  @override
  Future<String> share(String listId, {DateTime? expiresAt}) async {
    shares.add((listId, expiresAt));
    const token = 'token-0123456789abcdef0123456789abcdef';
    _swapList(
      listId,
      (l) => Wishlist(
        id: l.id,
        kind: l.kind,
        title: l.title,
        occasion: l.occasion,
        budgetCents: l.budgetCents,
        shareToken: token,
        shareExpiresAt: expiresAt,
      ),
    );
    return token;
  }

  @override
  Future<void> revokeShare(String listId) async {
    revoked.add(listId);
    final l = _list(listId)!;
    _swapList(
      listId,
      (_) => Wishlist(
        id: l.id,
        kind: l.kind,
        title: l.title,
        occasion: l.occasion,
        budgetCents: l.budgetCents,
      ),
    );
  }
}
