import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../upload/domain/my_video.dart';
import '../../upload/domain/tagging.dart';
import '../domain/wish.dart';

part 'wishlist_repository.g.dart';

/// Wunschprofil, Listen, Reservieren und Teilen-Links. Wer was sieht
/// (Überraschung, Elternregel, ausgeblendete Wünsche) entscheidet das Backend.
abstract interface class WishlistRepository {
  Future<ProfileOverview> overview(String profileId);

  /// Einem (öffentlichen) Profil folgen oder entfolgen.
  Future<void> setFollow(String profileId, {required bool on});
  Future<List<Wishlist>> lists(String profileId);
  Future<List<Wish>> items(String listId, {WishFilter filter});
  Future<List<OwnedProduct>> owned(String profileId);
  Future<List<SavedVideo>> saved(String profileId);
  Future<void> unsave(String profileId, String videoId);

  /// Live-Videos eines Creators (Besucheransicht).
  Future<List<MyVideo>> creatorVideos(String profileId);

  Future<void> updateWish(
    String itemId, {
    required int priority,
    required String? note,
    required Occasion? occasion,
    required bool hidden,
  });
  Future<void> removeWish(String itemId);
  Future<void> reorder(String listId, List<String> itemIds);

  Future<String> createList(
    String profileId, {
    required String title,
    Occasion? occasion,
    int? budgetCents,
    DateTime? eventDate,
    List<ListPartner> partners = const [],
  });
  Future<void> updateList(
    String listId, {
    required String title,
    Occasion? occasion,
    int? budgetCents,
    DateTime? eventDate,
    List<ListPartner> partners = const [],
  });
  Future<void> deleteList(String listId);
  Future<int> addToList(String listId, List<String> productIds);

  /// "Hat schon" als freier Text (Profile ohne App).
  Future<void> addCustomOwned(String profileId, {required String title});

  /// Freier Wunsch ohne Produkt aus dem Katalog (nur Text); liefert die
  /// ID des neuen Eintrags.
  Future<String> addCustomWish(
    String listId, {
    required String title,
    String? note,
    int? priceCents,
  });

  /// Woher man von dem Wunsch weiß (nur Verwalter).
  Future<void> setWishSource(String itemId, WishSource source, {String? name});

  /// Liste per Teilen-Link; null bei ungültigem/abgelaufenem Link.
  Future<SharedWishlist?> sharedList(String token);

  /// Reservieren über den Link (eigenes Hauptprofil).
  Future<void> reserveShared(String token, String itemId);

  Future<void> reserve(String itemId);
  Future<void> cancelReservation(String itemId);

  /// Erzeugt (oder erneuert) den Teilen-Link und liefert das Token.
  Future<String> share(String listId, {DateTime? expiresAt});
  Future<void> revokeShare(String listId);
}

@Riverpod(keepAlive: true)
WishlistRepository wishlistRepository(Ref ref) =>
    SupabaseWishlistRepository(ref.watch(supabaseClientProvider));

class SupabaseWishlistRepository implements WishlistRepository {
  SupabaseWishlistRepository(this._client);

  final SupabaseClient _client;

  List<Map<String, dynamic>> _rows(Object? data) =>
      (data as List<dynamic>).cast<Map<String, dynamic>>();

  @override
  Future<ProfileOverview> overview(String profileId) => guard(() async {
    final data = await _client.rpc<Map<String, dynamic>>(
      'get_profile_overview',
      params: {'p_profile_id': profileId},
    );
    return ProfileOverview.fromJson(data);
  });

  @override
  Future<void> addCustomOwned(String profileId, {required String title}) =>
      guard(
        () => _client.rpc<String>(
          'add_custom_owned',
          params: {'p_profile_id': profileId, 'p_title': title},
        ),
      );

  @override
  Future<void> setWishSource(
    String itemId,
    WishSource source, {
    String? name,
  }) => guard(
    () => _client.rpc<void>(
      'set_wish_source',
      params: {'p_item_id': itemId, 'p_source': source.dbValue, 'p_name': name},
    ),
  );

  @override
  Future<String> addCustomWish(
    String listId, {
    required String title,
    String? note,
    int? priceCents,
  }) => guard(
    () => _client.rpc<String>(
      'add_custom_wish',
      params: {
        'p_wishlist_id': listId,
        'p_title': title,
        'p_note': note,
        'p_price_cents': priceCents,
      },
    ),
  );

  @override
  Future<void> setFollow(String profileId, {required bool on}) => guard(
    () => _client.rpc<void>(
      'set_follow',
      params: {'p_profile_id': profileId, 'p_on': on},
    ),
  );

  @override
  Future<List<Wishlist>> lists(String profileId) => guard(() async {
    final data = await _client.rpc<List<dynamic>>(
      'get_wishlists',
      params: {'p_profile_id': profileId},
    );
    return _rows(data).map(Wishlist.fromJson).toList();
  });

  @override
  Future<List<Wish>> items(
    String listId, {
    WishFilter filter = const WishFilter(),
  }) => guard(() async {
    final data = await _client.rpc<List<dynamic>>(
      'get_wishlist_items',
      params: {'p_wishlist_id': listId, ...filter.toParams()},
    );
    return _rows(data).map(Wish.fromJson).toList();
  });

  @override
  Future<List<OwnedProduct>> owned(String profileId) => guard(() async {
    final data = await _client.rpc<List<dynamic>>(
      'get_owned_products',
      params: {'p_profile_id': profileId},
    );
    return _rows(data).map(OwnedProduct.fromJson).toList();
  });

  @override
  Future<List<SavedVideo>> saved(String profileId) => guard(() async {
    final rows = await _client
        .from('saves')
        .select(
          'video_id, folder_id, created_at, '
          'videos(caption, thumbnail_url, products(title, image_url))',
        )
        .eq('profile_id', profileId)
        .order('created_at', ascending: false)
        .limit(200);
    return rows.map(SavedVideo.fromJson).toList();
  });

  @override
  Future<void> unsave(String profileId, String videoId) => guard(() async {
    await _client
        .from('saves')
        .delete()
        .eq('profile_id', profileId)
        .eq('video_id', videoId);
  });

  @override
  Future<List<MyVideo>> creatorVideos(String profileId) => guard(() async {
    final rows = await _client
        .from('videos')
        .select(
          'id, status, created_at, caption, thumbnail_url, moderation_reason, '
          'is_ad, duration_ms, products(title)',
        )
        .eq('creator_profile_id', profileId)
        .eq('status', 'live')
        .order('published_at', ascending: false)
        .limit(100);
    return rows.map(MyVideo.fromJson).toList();
  });

  @override
  Future<void> updateWish(
    String itemId, {
    required int priority,
    required String? note,
    required Occasion? occasion,
    required bool hidden,
  }) => guard(() async {
    await _client
        .from('wishlist_items')
        .update({
          'priority': priority,
          'note': note,
          'occasion': occasion?.dbValue ?? 'any',
          'hidden': hidden,
        })
        .eq('id', itemId);
  });

  @override
  Future<void> removeWish(String itemId) => guard(() async {
    await _client.from('wishlist_items').delete().eq('id', itemId);
  });

  @override
  Future<void> reorder(String listId, List<String> itemIds) => guard(() async {
    await _client.rpc<void>(
      'reorder_wishlist',
      params: {'p_wishlist_id': listId, 'p_item_ids': itemIds},
    );
  });

  @override
  Future<String> createList(
    String profileId, {
    required String title,
    Occasion? occasion,
    int? budgetCents,
    DateTime? eventDate,
    List<ListPartner> partners = const [],
  }) => guard(
    () => _client.rpc<String>(
      'create_wishlist',
      params: {
        'p_profile_id': profileId,
        'p_title': title,
        'p_occasion': occasion?.dbValue,
        'p_budget_cents': budgetCents,
        'p_event_date': _date(eventDate),
        'p_partner_ids': [for (final p in partners) p.profileId],
      },
    ),
  );

  static String? _date(DateTime? d) => d == null
      ? null
      : '${d.year.toString().padLeft(4, '0')}-'
            '${d.month.toString().padLeft(2, '0')}-'
            '${d.day.toString().padLeft(2, '0')}';

  @override
  Future<void> updateList(
    String listId, {
    required String title,
    Occasion? occasion,
    int? budgetCents,
    DateTime? eventDate,
    List<ListPartner> partners = const [],
  }) => guard(
    () => _client.rpc<void>(
      'update_wishlist',
      params: {
        'p_wishlist_id': listId,
        'p_title': title,
        'p_occasion': occasion?.dbValue,
        'p_budget_cents': budgetCents,
        'p_event_date': _date(eventDate),
        'p_partner_ids': [for (final p in partners) p.profileId],
      },
    ),
  );

  @override
  Future<void> deleteList(String listId) => guard(() async {
    await _client.from('wishlists').delete().eq('id', listId);
  });

  @override
  Future<int> addToList(String listId, List<String> productIds) => guard(
    () => _client.rpc<int>(
      'add_to_wishlist',
      params: {'p_wishlist_id': listId, 'p_product_ids': productIds},
    ),
  );

  @override
  Future<void> reserve(String itemId) => guard(() async {
    await _client.rpc<void>(
      'reserve_wishlist_item',
      params: {'p_item_id': itemId},
    );
  });

  @override
  Future<SharedWishlist?> sharedList(String token) => guard(() async {
    final json = await _client.rpc<Map<String, dynamic>?>(
      'get_shared_wishlist',
      params: {'p_token': token},
    );
    return json == null ? null : SharedWishlist.fromJson(json);
  });

  @override
  Future<void> reserveShared(String token, String itemId) => guard(() async {
    await _client.rpc<void>(
      'reserve_shared_list_item',
      params: {'p_token': token, 'p_item_id': itemId},
    );
  });

  @override
  Future<void> cancelReservation(String itemId) => guard(() async {
    await _client.rpc<void>(
      'cancel_reservation',
      params: {'p_item_id': itemId},
    );
  });

  @override
  Future<String> share(String listId, {DateTime? expiresAt}) => guard(
    () => _client.rpc<String>(
      'create_wishlist_share',
      params: {
        'p_wishlist_id': listId,
        'p_expires_at': expiresAt?.toUtc().toIso8601String(),
      },
    ),
  );

  @override
  Future<void> revokeShare(String listId) => guard(() async {
    await _client.rpc<void>(
      'revoke_wishlist_share',
      params: {'p_wishlist_id': listId},
    );
  });
}
