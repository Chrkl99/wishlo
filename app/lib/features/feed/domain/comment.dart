/// Kommentar unter einem Video; Antworten haben [parentId] (eine Ebene).
class Comment {
  const Comment({
    required this.id,
    required this.body,
    required this.createdAt,
    required this.authorProfileId,
    required this.authorName,
    this.parentId,
    this.authorHandle,
    this.authorAvatarUrl,
    this.authorAvatarPreset,
    this.likeCount = 0,
    this.likedByMe = false,
    this.isMine = false,
    this.canDelete = false,
    this.byCreator = false,
  });

  final String id;
  final String? parentId;
  final String body;
  final DateTime createdAt;
  final String authorProfileId;
  final String authorName;
  final String? authorHandle;
  final String? authorAvatarUrl;
  final String? authorAvatarPreset;
  final int likeCount;
  final bool likedByMe;
  final bool isMine;
  final bool canDelete;
  final bool byCreator;

  factory Comment.fromJson(Map<String, dynamic> json) => Comment(
    id: json['id'] as String,
    parentId: json['parent_id'] as String?,
    body: json['body'] as String,
    createdAt: DateTime.parse(json['created_at'] as String),
    authorProfileId: json['author_profile_id'] as String,
    authorName: json['author_name'] as String,
    authorHandle: json['author_handle'] as String?,
    authorAvatarUrl: json['author_avatar_url'] as String?,
    authorAvatarPreset: json['author_avatar_preset'] as String?,
    likeCount: json['like_count'] as int? ?? 0,
    likedByMe: json['liked_by_me'] as bool? ?? false,
    isMine: json['is_mine'] as bool? ?? false,
    canDelete: json['can_delete'] as bool? ?? false,
    byCreator: json['by_creator'] as bool? ?? false,
  );

  Comment withLike({required bool on}) => Comment(
    id: id,
    parentId: parentId,
    body: body,
    createdAt: createdAt,
    authorProfileId: authorProfileId,
    authorName: authorName,
    authorHandle: authorHandle,
    authorAvatarUrl: authorAvatarUrl,
    authorAvatarPreset: authorAvatarPreset,
    likeCount: (likeCount + (on == likedByMe ? 0 : (on ? 1 : -1))).clamp(
      0,
      1 << 31,
    ),
    likedByMe: on,
    isMine: isMine,
    canDelete: canDelete,
    byCreator: byCreator,
  );
}

/// Ein Kommentar mit seinen Antworten.
class CommentThread {
  const CommentThread(this.comment, this.replies);
  final Comment comment;
  final List<Comment> replies;
}

/// Gruppiert eine flache Liste in Threads: neueste oben, Antworten chronologisch.
/// Antworten ohne sichtbaren Elternkommentar fallen weg.
List<CommentThread> buildThreads(List<Comment> comments) {
  final top = comments.where((c) => c.parentId == null).toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  final replies = <String, List<Comment>>{};
  for (final c in comments.where((c) => c.parentId != null)) {
    replies.putIfAbsent(c.parentId!, () => []).add(c);
  }
  return [
    for (final c in top)
      CommentThread(
        c,
        (replies[c.id] ?? [])
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt)),
      ),
  ];
}
