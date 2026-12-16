import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/errors/app_failure.dart';
import '../../upload/domain/my_video.dart';
import '../../upload/domain/tagging.dart';
import '../data/wishlist_repository.dart';
import '../domain/wish.dart';

part 'wishlist_controller.g.dart';

@riverpod
Future<ProfileOverview> profileOverview(Ref ref, String profileId) =>
    ref.watch(wishlistRepositoryProvider).overview(profileId);

@riverpod
Future<List<Wishlist>> wishlists(Ref ref, String profileId) =>
    ref.watch(wishlistRepositoryProvider).lists(profileId);

@riverpod
Future<List<OwnedProduct>> ownedProducts(Ref ref, String profileId) =>
    ref.watch(wishlistRepositoryProvider).owned(profileId);

@riverpod
Future<List<MyVideo>> creatorVideos(Ref ref, String profileId) =>
    ref.watch(wishlistRepositoryProvider).creatorVideos(profileId);

/// Gespeicherte Videos des Profils (nur für mich).
@riverpod
class SavedVideos extends _$SavedVideos {
  @override
  Future<List<SavedVideo>> build(String profileId) =>
      ref.watch(wishlistRepositoryProvider).saved(profileId);

  Future<void> remove(String videoId) async {
    final before = state.value;
    if (before != null) {
      state = AsyncData(before.where((v) => v.videoId != videoId).toList());
    }
    try {
      await ref.read(wishlistRepositoryProvider).unsave(profileId, videoId);
    } catch (_) {
      if (ref.mounted && before != null) state = AsyncData(before);
      rethrow;
    }
  }
}

/// Einträge einer Liste mit Filter. Änderungen erscheinen sofort und werden
/// bei einem Fehler zurückgenommen.
@riverpod
class WishItems extends _$WishItems {
  @override
  Future<List<Wish>> build(String listId, WishFilter filter) =>
      ref.watch(wishlistRepositoryProvider).items(listId, filter: filter);

  WishlistRepository get _repo => ref.read(wishlistRepositoryProvider);

  Future<void> _optimistic(
    List<Wish> Function(List<Wish> items) change,
    Future<void> Function() action,
  ) async {
    final before = state.value;
    if (before != null) state = AsyncData(change(before));
    try {
      await action();
    } catch (_) {
      if (ref.mounted && before != null) state = AsyncData(before);
      rethrow;
    }
  }

  List<Wish> _replace(List<Wish> items, String id, Wish Function(Wish) f) => [
    for (final w in items) w.itemId == id ? f(w) : w,
  ];

  Future<void> reserve(String itemId) => _optimistic(
    (items) => _replace(
      items,
      itemId,
      (w) => w.copyWith(status: WishStatus.reservedByMe),
    ),
    () => _repo.reserve(itemId),
  );

  Future<void> cancel(String itemId) => _optimistic(
    (items) => _replace(
      items,
      itemId,
      (w) => w.copyWith(status: WishStatus.free, reservedByName: null),
    ),
    () => _repo.cancelReservation(itemId),
  );

  Future<void> save(Wish wish) => _optimistic(
    (items) => _replace(items, wish.itemId, (_) => wish),
    () => _repo.updateWish(
      wish.itemId,
      priority: wish.priority,
      note: wish.note,
      occasion: wish.occasion,
      hidden: wish.hidden,
    ),
  );

  /// Woher man von dem Wunsch weiß (Profile ohne App).
  Future<void> setSource(String itemId, WishSource source, {String? name}) =>
      _optimistic(
        (items) => _replace(
          items,
          itemId,
          (w) => w.copyWith(
            source: source,
            sourceName: source == WishSource.other ? name : null,
          ),
        ),
        () => _repo.setWishSource(itemId, source, name: name),
      );

  Future<void> remove(String itemId) => _optimistic(
    (items) => items.where((w) => w.itemId != itemId).toList(),
    () => _repo.removeWish(itemId),
  );

  /// [to] ist die Zielposition nach dem Herausnehmen (wie `onReorderItem`).
  Future<void> move(int from, int to) {
    final items = [...?state.value];
    if (from < 0 || from >= items.length) return Future.value();
    final moved = items.removeAt(from);
    items.insert(to.clamp(0, items.length), moved);
    return _optimistic(
      (_) => items,
      () => _repo.reorder(listId, [for (final w in items) w.itemId]),
    );
  }
}

/// Listen anlegen, ändern, teilen (für Inhaber und Eltern).
/// keepAlive: wird nur per read() benutzt; ohne Zuhörer wäre `ref`
/// nach dem ersten await schon entsorgt.
@Riverpod(keepAlive: true)
class WishlistActions extends _$WishlistActions {
  @override
  void build(String profileId) {}

  WishlistRepository get _repo => ref.read(wishlistRepositoryProvider);

  void _refresh() => ref.invalidate(wishlistsProvider(profileId));

  Future<String> create({
    required String title,
    Occasion? occasion,
    int? budgetCents,
    DateTime? eventDate,
    List<ListPartner> partners = const [],
  }) async {
    final id = await _repo.createList(
      profileId,
      title: title,
      occasion: occasion,
      budgetCents: budgetCents,
      eventDate: eventDate,
      partners: partners,
    );
    // Gemeinsame Liste: Partnerprofile neu laden
    for (final p in partners) {
      ref.invalidate(wishlistsProvider(p.profileId));
    }
    _refresh();
    return id;
  }

  Future<void> update(
    String listId, {
    required String title,
    Occasion? occasion,
    int? budgetCents,
    DateTime? eventDate,
    List<ListPartner> partners = const [],
  }) async {
    await _repo.updateList(
      listId,
      title: title,
      occasion: occasion,
      budgetCents: budgetCents,
      eventDate: eventDate,
      partners: partners,
    );
    _refresh();
  }

  Future<void> delete(String listId) async {
    await _repo.deleteList(listId);
    _refresh();
  }

  Future<int> add(String listId, List<String> productIds) async {
    final n = await _repo.addToList(listId, productIds);
    _refresh();
    ref.invalidate(wishItemsProvider(listId, const WishFilter()));
    return n;
  }

  /// Liefert die ID des neuen Eintrags. [source]: woher man davon weiß
  /// (Profile ohne App).
  Future<String> addCustom(
    String listId, {
    required String title,
    String? note,
    int? priceCents,
    WishSource? source,
    String? sourceName,
  }) async {
    final id = await _repo.addCustomWish(
      listId,
      title: title,
      note: note,
      priceCents: priceCents,
    );
    if (source != null) {
      await _repo.setWishSource(id, source, name: sourceName);
    }
    _refresh();
    ref.invalidate(wishItemsProvider);
    return id;
  }

  /// "Hat schon" als Text (Profile ohne App).
  Future<void> addOwned(String title) async {
    await _repo.addCustomOwned(profileId, title: title);
    ref.invalidate(ownedProductsProvider(profileId));
  }

  Future<String> share(String listId, {DateTime? expiresAt}) async {
    final token = await _repo.share(listId, expiresAt: expiresAt);
    _refresh();
    return token;
  }

  Future<void> revoke(String listId) async {
    await _repo.revokeShare(listId);
    _refresh();
  }
}

/// Liste, die per Teilen-Link in der App geöffnet wurde.
@riverpod
class SharedList extends _$SharedList {
  @override
  Future<SharedWishlist?> build(String token) =>
      ref.watch(wishlistRepositoryProvider).sharedList(token);

  WishlistRepository get _repo => ref.read(wishlistRepositoryProvider);

  Future<void> _optimistic(
    String itemId,
    Wish Function(Wish) change,
    Future<void> Function() action,
  ) async {
    final before = state.value;
    if (before != null) {
      state = AsyncData(
        before.withItems([
          for (final w in before.items) w.itemId == itemId ? change(w) : w,
        ]),
      );
    }
    try {
      await action();
    } catch (e) {
      if (!ref.mounted) rethrow;
      // Konflikt: jemand anderes war schneller, also neu laden
      if (e is ConflictFailure) {
        ref.invalidateSelf();
      } else if (before != null) {
        state = AsyncData(before);
      }
      rethrow;
    }
  }

  Future<void> reserve(String itemId) => _optimistic(
    itemId,
    (w) => w.copyWith(status: WishStatus.reservedByMe),
    () => _repo.reserveShared(token, itemId),
  );

  Future<void> cancel(String itemId) => _optimistic(
    itemId,
    (w) => w.copyWith(status: WishStatus.free, reservedByName: null),
    () => _repo.cancelReservation(itemId),
  );
}
