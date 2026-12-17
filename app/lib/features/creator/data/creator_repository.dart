import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../domain/creator_earnings.dart';
import '../domain/creator_status.dart';

part 'creator_repository.g.dart';

/// Creator-Bewerbung und eigener Creator-Status.
abstract interface class CreatorRepository {
  Future<CreatorStatus> myStatus();
  Future<void> apply(CreatorApplication application);

  /// Klicks, Käufe und Provision je Video und gesamt (nur eigene).
  Future<CreatorEarnings> earnings();
}

class SupabaseCreatorRepository implements CreatorRepository {
  SupabaseCreatorRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<CreatorStatus> myStatus() => guard(() async {
    final res = await _client.rpc<Map<String, dynamic>>(
      'get_my_creator_status',
    );
    return CreatorStatus.fromJson(res);
  });

  @override
  Future<void> apply(CreatorApplication a) => guard(
    () => _client.rpc<void>(
      'apply_as_creator',
      params: {
        'p_display_name': a.displayName.trim(),
        'p_social_url': a.socialUrl.trim(),
        'p_follower_count': a.followerCount,
        'p_description': a.description.trim(),
        'p_accept_guidelines': a.acceptGuidelines,
        'p_accept_terms': a.acceptTerms,
      },
    ),
  );

  @override
  Future<CreatorEarnings> earnings() => guard(() async {
    final res = await _client.rpc<Map<String, dynamic>>('get_creator_earnings');
    return CreatorEarnings.fromJson(res);
  });
}

@Riverpod(keepAlive: true)
CreatorRepository creatorRepository(Ref ref) =>
    SupabaseCreatorRepository(ref.watch(supabaseClientProvider));
