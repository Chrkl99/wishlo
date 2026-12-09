import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../profile/presentation/my_profiles_controller.dart';
import '../data/comments_repository.dart';
import '../data/feed_repository.dart';
import '../domain/comment.dart';
import '../domain/feed_item.dart';

part 'comments_controller.g.dart';

/// Kommentare eines Videos. Schreiben immer als Hauptprofil
/// (Kinderprofile kommentieren nicht; das Backend erzwingt das).
@riverpod
class CommentsController extends _$CommentsController {
  @override
  Future<List<Comment>> build(String videoId) =>
      ref.watch(commentsRepositoryProvider).list(videoId);

  CommentsRepository get _repo => ref.read(commentsRepositoryProvider);

  Future<String> _mainProfileId() async =>
      (await ref.read(myProfilesControllerProvider.future)).main.id;

  Future<void> add(String body, {String? parentId}) async {
    await _repo.add(
      videoId: videoId,
      profileId: await _mainProfileId(),
      body: body,
      parentId: parentId,
    );
    ref.invalidateSelf();
    await future;
  }

  Future<void> delete(String commentId) async {
    await _repo.delete(commentId);
    _drop(commentId);
  }

  Future<void> report(String commentId, ReportReason reason) async {
    await ref
        .read(feedRepositoryProvider)
        .report(
          reporterProfileId: await _mainProfileId(),
          target: ReportTarget.comment,
          targetId: commentId,
          reason: reason,
        );
    _drop(commentId);
  }

  /// Kommentar und seine Antworten aus der Liste nehmen.
  void _drop(String commentId) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current
          .where((c) => c.id != commentId && c.parentId != commentId)
          .toList(),
    );
  }

  Future<void> toggleLike(String commentId) async {
    final current = state.value;
    if (current == null) return;
    final before = current.firstWhere((c) => c.id == commentId);
    final on = !before.likedByMe;
    state = AsyncData([
      for (final c in current) c.id == commentId ? c.withLike(on: on) : c,
    ]);
    try {
      await _repo.setLiked(
        commentId: commentId,
        profileId: await _mainProfileId(),
        on: on,
      );
    } catch (_) {
      final latest = state.value ?? current;
      state = AsyncData([
        for (final c in latest) c.id == commentId ? before : c,
      ]);
      rethrow;
    }
  }
}
