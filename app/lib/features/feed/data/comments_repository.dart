import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../domain/comment.dart';

part 'comments_repository.g.dart';

abstract interface class CommentsRepository {
  Future<List<Comment>> list(String videoId);
  Future<void> add({
    required String videoId,
    required String profileId,
    required String body,
    String? parentId,
  });
  Future<void> delete(String commentId);
  Future<void> setLiked({
    required String commentId,
    required String profileId,
    required bool on,
  });
}

class SupabaseCommentsRepository implements CommentsRepository {
  SupabaseCommentsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<Comment>> list(String videoId) => guard(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'get_comments',
      params: {'p_video_id': videoId},
    );
    return rows.cast<Map<String, dynamic>>().map(Comment.fromJson).toList();
  });

  @override
  Future<void> add({
    required String videoId,
    required String profileId,
    required String body,
    String? parentId,
  }) => guard(
    () => _client.from('comments').insert({
      'video_id': videoId,
      'profile_id': profileId,
      'parent_id': parentId,
      'body': body.trim(),
    }),
  );

  @override
  Future<void> delete(String commentId) =>
      guard(() => _client.from('comments').delete().eq('id', commentId));

  @override
  Future<void> setLiked({
    required String commentId,
    required String profileId,
    required bool on,
  }) => guard(() async {
    if (on) {
      await _client.from('comment_likes').upsert({
        'comment_id': commentId,
        'profile_id': profileId,
      }, ignoreDuplicates: true);
    } else {
      await _client
          .from('comment_likes')
          .delete()
          .eq('comment_id', commentId)
          .eq('profile_id', profileId);
    }
  });
}

@Riverpod(keepAlive: true)
CommentsRepository commentsRepository(Ref ref) =>
    SupabaseCommentsRepository(ref.watch(supabaseClientProvider));
