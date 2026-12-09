import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../domain/feed_item.dart';

part 'feed_repository.g.dart';

/// Feed, Reaktionen, Speichern, Vormerken, Signale und Melden.
/// Gewichtung und Sichtbarkeit (z. B. Altersgruppe) entscheidet das Backend.
abstract interface class FeedRepository {
  Future<List<FeedItem>> fetch({
    required String profileId,
    required FeedTab tab,
    int limit = 8,
    List<String> exclude = const [],
  });

  Future<void> setReaction({
    required String profileId,
    required FeedItem item,
    required Reaction reaction,
    required bool on,
  });

  Future<void> setSaved({
    required String profileId,
    required String videoId,
    required bool on,
    String? folderId,
  });

  Future<List<SaveFolder>> folders(String profileId);
  Future<SaveFolder> createFolder(String profileId, String name);

  Future<void> recordView({
    required String profileId,
    required String videoId,
    required int watchMs,
    required bool completed,
  });

  Future<void> recordShare({
    required String profileId,
    required String videoId,
  });

  Future<List<Offer>> offers(String productId);

  Future<List<Earmark>> earmarks({
    required String mainProfileId,
    required String productId,
  });

  Future<void> addEarmark({
    required String mainProfileId,
    required FeedItem item,
    String? forProfileId,
    String? forLabel,
  });

  Future<void> removeEarmark(String earmarkId);

  /// Doppelte Meldungen gelten als erledigt.
  Future<void> report({
    required String reporterProfileId,
    required ReportTarget target,
    required String targetId,
    required ReportReason reason,
  });
}

class SupabaseFeedRepository implements FeedRepository {
  SupabaseFeedRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<FeedItem>> fetch({
    required String profileId,
    required FeedTab tab,
    int limit = 8,
    List<String> exclude = const [],
  }) => guard(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'get_feed',
      params: {
        'p_profile_id': profileId,
        'p_tab': tab.dbValue,
        'p_limit': limit,
        'p_exclude': exclude,
      },
    );
    return rows
        .cast<Map<String, dynamic>>()
        .map(FeedItem.fromJson)
        .toList(growable: false);
  });

  @override
  Future<void> setReaction({
    required String profileId,
    required FeedItem item,
    required Reaction reaction,
    required bool on,
  }) => guard(() async {
    if (on) {
      await _client
          .from('reactions')
          .upsert(
            {
              'profile_id': profileId,
              'product_id': item.productId,
              'video_id': item.videoId,
              'type': reaction.dbValue,
            },
            onConflict: 'profile_id,product_id,type',
            ignoreDuplicates: true,
          );
    } else {
      await _client
          .from('reactions')
          .delete()
          .eq('profile_id', profileId)
          .eq('product_id', item.productId)
          .eq('type', reaction.dbValue);
    }
  });

  @override
  Future<void> setSaved({
    required String profileId,
    required String videoId,
    required bool on,
    String? folderId,
  }) => guard(() async {
    if (on) {
      await _client.from('saves').upsert({
        'profile_id': profileId,
        'video_id': videoId,
        'folder_id': folderId,
      }, onConflict: 'profile_id,video_id');
    } else {
      await _client
          .from('saves')
          .delete()
          .eq('profile_id', profileId)
          .eq('video_id', videoId);
    }
  });

  @override
  Future<List<SaveFolder>> folders(String profileId) => guard(() async {
    final rows = await _client
        .from('save_folders')
        .select('id, name')
        .eq('profile_id', profileId)
        .order('name');
    return [
      for (final r in rows)
        SaveFolder(id: r['id'] as String, name: r['name'] as String),
    ];
  });

  @override
  Future<SaveFolder> createFolder(String profileId, String name) =>
      guard(() async {
        final row = await _client
            .from('save_folders')
            .insert({'profile_id': profileId, 'name': name.trim()})
            .select('id, name')
            .single();
        return SaveFolder(id: row['id'] as String, name: row['name'] as String);
      });

  @override
  Future<void> recordView({
    required String profileId,
    required String videoId,
    required int watchMs,
    required bool completed,
  }) => guard(
    () => _client.rpc<void>(
      'record_view',
      params: {
        'p_profile_id': profileId,
        'p_video_id': videoId,
        'p_watch_ms': watchMs,
        'p_completed': completed,
      },
    ),
  );

  @override
  Future<void> recordShare({
    required String profileId,
    required String videoId,
  }) => guard(
    () => _client.rpc<void>(
      'record_share',
      params: {'p_profile_id': profileId, 'p_video_id': videoId},
    ),
  );

  @override
  Future<List<Offer>> offers(String productId) => guard(() async {
    final freshSince = DateTime.now()
        .toUtc()
        .subtract(const Duration(hours: 6))
        .toIso8601String();
    final rows = await _client
        .from('offers')
        .select(
          'merchant, price_cents, shipping_cents, currency, delivery_time, '
          'url, affiliate_url',
        )
        .eq('product_id', productId)
        .eq('country', 'DE')
        .gte('fetched_at', freshSince);
    return rows.map(Offer.fromJson).toList()
      ..sort((a, b) => a.totalCents.compareTo(b.totalCents));
  });

  @override
  Future<List<Earmark>> earmarks({
    required String mainProfileId,
    required String productId,
  }) => guard(() async {
    final rows = await _client
        .from('earmarks')
        .select(
          'id, for_profile_id, for_label, friend:profiles!earmarks_for_profile_id_fkey(name)',
        )
        .eq('profile_id', mainProfileId)
        .eq('product_id', productId)
        .order('created_at');
    return [
      for (final r in rows)
        Earmark(
          id: r['id'] as String,
          forProfileId: r['for_profile_id'] as String?,
          forName:
              (r['friend'] as Map<String, dynamic>?)?['name'] as String? ??
              r['for_label'] as String?,
        ),
    ];
  });

  @override
  Future<void> addEarmark({
    required String mainProfileId,
    required FeedItem item,
    String? forProfileId,
    String? forLabel,
  }) => guard(
    () => _client.from('earmarks').insert({
      'profile_id': mainProfileId,
      'product_id': item.productId,
      'video_id': item.videoId,
      'for_profile_id': forProfileId,
      'for_label': forLabel?.trim(),
    }),
  );

  @override
  Future<void> removeEarmark(String earmarkId) =>
      guard(() => _client.from('earmarks').delete().eq('id', earmarkId));

  @override
  Future<void> report({
    required String reporterProfileId,
    required ReportTarget target,
    required String targetId,
    required ReportReason reason,
  }) async {
    try {
      await guard(
        () => _client.from('reports').insert({
          'reporter_profile_id': reporterProfileId,
          'target_type': target.dbValue,
          'target_id': targetId,
          'reason': reason.name,
        }),
      );
    } on ConflictFailure {
      // Schon gemeldet – für den Nutzer ist das erledigt.
    }
  }
}

@Riverpod(keepAlive: true)
FeedRepository feedRepository(Ref ref) =>
    SupabaseFeedRepository(ref.watch(supabaseClientProvider));
