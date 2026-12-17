import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../domain/birthday.dart';
import '../domain/friend.dart';
import '../domain/person_occasion.dart';

part 'friends_repository.g.dart';

abstract interface class FriendsRepository {
  Future<FriendOverview> fetchOverview(String myProfileId);
  Future<List<FriendSummary>> search(String query);
  Future<FriendRelation> sendRequest(String profileId);
  Future<void> respond(String profileId, {required bool accept});
  Future<void> remove(String profileId);

  /// Geburtstage der Freunde und eigene Anlässe (unsortiert).
  Future<List<PersonOccasion>> occasions(String myProfileId);
  Future<void> addOccasion({
    required String name,
    required String title,
    required Birthday date,
    String? profileId,
    bool yearly = true,
    int? year,
  });
  Future<void> removeOccasion(String id);
}

class SupabaseFriendsRepository implements FriendsRepository {
  SupabaseFriendsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<PersonOccasion>> occasions(String myProfileId) => guard(() async {
    final rows = await _client.rpc<List<dynamic>>('get_occasions');
    return [
      for (final r in rows.cast<Map<String, dynamic>>())
        PersonOccasion.fromJson(r),
    ];
  });

  @override
  Future<void> addOccasion({
    required String name,
    required String title,
    required Birthday date,
    String? profileId,
    bool yearly = true,
    int? year,
  }) => guard(
    () => _client.rpc<String>(
      'add_occasion',
      params: {
        'p_name': name.trim(),
        'p_title': title.trim(),
        'p_day': date.day,
        'p_month': date.month,
        'p_profile_id': profileId,
        'p_yearly': yearly,
        'p_year': year,
      },
    ),
  );

  /// Nur selbst eingetragene Anlässe lassen sich löschen.
  @override
  Future<void> removeOccasion(String id) =>
      guard(() => _client.from('occasions').delete().eq('id', id));

  static const _person = 'id, name, handle, avatar_url, avatar_preset';

  @override
  Future<FriendOverview> fetchOverview(String myProfileId) => guard(() async {
    final rows = await _client
        .from('friendships')
        .select(
          'profile_a, profile_b, status, '
          'a:profiles!friendships_profile_a_fkey($_person), '
          'b:profiles!friendships_profile_b_fkey($_person)',
        )
        .neq('status', 'blocked')
        .order('updated_at', ascending: false);

    final friends = <FriendSummary>[];
    final incoming = <FriendSummary>[];
    final outgoing = <FriendSummary>[];
    for (final row in rows) {
      final iAmA = row['profile_a'] == myProfileId;
      final other = row[iAmA ? 'b' : 'a'] as Map<String, dynamic>?;
      if (other == null) continue;
      final relation = row['status'] == 'accepted'
          ? FriendRelation.friend
          : (iAmA ? FriendRelation.outgoing : FriendRelation.incoming);
      final summary = _summary(other, relation);
      switch (relation) {
        case FriendRelation.friend:
          friends.add(summary);
        case FriendRelation.incoming:
          incoming.add(summary);
        case FriendRelation.outgoing:
          outgoing.add(summary);
        case FriendRelation.none:
          break;
      }
    }
    friends.sort(
      (x, y) => x.name.toLowerCase().compareTo(y.name.toLowerCase()),
    );
    return FriendOverview(
      friends: friends,
      incoming: incoming,
      outgoing: outgoing,
    );
  });

  @override
  Future<List<FriendSummary>> search(String query) => guard(() async {
    final rows = await _client.rpc(
      'search_profiles',
      params: {'p_query': query},
    ) as List;
    return [
      for (final r in rows.cast<Map<String, dynamic>>())
        FriendSummary(
          profileId: r['profile_id'] as String,
          name: r['name'] as String,
          handle: r['handle'] as String?,
          avatarUrl: r['avatar_url'] as String?,
          avatarPreset: r['avatar_preset'] as String?,
          relation: FriendRelation.fromDb(r['relation'] as String?),
        ),
    ];
  });

  @override
  Future<FriendRelation> sendRequest(String profileId) => guard(() async {
    final result = await _client.rpc(
      'send_friend_request',
      params: {'p_profile_id': profileId},
    );
    return FriendRelation.fromDb(result as String?);
  });

  @override
  Future<void> respond(String profileId, {required bool accept}) => guard(
    () => _client.rpc(
      'respond_friend_request',
      params: {'p_profile_id': profileId, 'p_accept': accept},
    ),
  );

  @override
  Future<void> remove(String profileId) => guard(
    () => _client.rpc('remove_friend', params: {'p_profile_id': profileId}),
  );

  static FriendSummary _summary(Map<String, dynamic> p, FriendRelation r) =>
      FriendSummary(
        profileId: p['id'] as String,
        name: p['name'] as String,
        handle: p['handle'] as String?,
        avatarUrl: p['avatar_url'] as String?,
        avatarPreset: p['avatar_preset'] as String?,
        relation: r,
      );
}

@Riverpod(keepAlive: true)
FriendsRepository friendsRepository(Ref ref) =>
    SupabaseFriendsRepository(ref.watch(supabaseClientProvider));
