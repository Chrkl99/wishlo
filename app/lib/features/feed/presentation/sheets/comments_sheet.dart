import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/app_failure_message.dart';
import '../../../../core/format/relative_time.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../../core/widgets/profile_avatar.dart';
import '../../../../core/widgets/snack.dart';
import '../../domain/comment.dart';
import '../comments_controller.dart';
import 'report_sheet.dart';

/// Kommentare unter einem Video: eine Ebene Antworten, Likes, Melden, Löschen.
/// [onCountChanged] meldet die neue Anzahl an den Feed zurück.
Future<void> showCommentsSheet(
  BuildContext context, {
  required String videoId,
  ValueChanged<int>? onCountChanged,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) =>
      CommentsSheet(videoId: videoId, onCountChanged: onCountChanged),
);

class CommentsSheet extends ConsumerStatefulWidget {
  const CommentsSheet({required this.videoId, this.onCountChanged, super.key});

  final String videoId;
  final ValueChanged<int>? onCountChanged;

  @override
  ConsumerState<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends ConsumerState<CommentsSheet> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  Comment? _replyTo;
  bool _sending = false;

  CommentsController get _controller =>
      ref.read(commentsControllerProvider(widget.videoId).notifier);

  @override
  void initState() {
    super.initState();
    _input.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final body = _input.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await _controller.add(body, parentId: _replyTo?.id);
      _input.clear();
      setState(() => _replyTo = null);
    } catch (e) {
      if (mounted) showFailure(context, e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _report(Comment c) async {
    final reason = await askReportReason(context);
    if (reason == null || !mounted) return;
    final l10n = AppLocalizations.of(context);
    try {
      await _controller.report(c.id, reason);
      if (mounted) showSnack(context, l10n.reportThanks);
    } catch (e) {
      if (mounted) showFailure(context, e);
    }
  }

  Future<void> _delete(Comment c) async {
    final l10n = AppLocalizations.of(context);
    try {
      await _controller.delete(c.id);
      if (mounted) showSnack(context, l10n.commentsDeleted);
    } catch (e) {
      if (mounted) showFailure(context, e);
    }
  }

  Future<void> _like(Comment c) async {
    try {
      await _controller.toggleLike(c.id);
    } catch (e) {
      if (mounted) showFailure(context, e);
    }
  }

  void _startReply(Comment c) {
    setState(() => _replyTo = c);
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final comments = ref.watch(commentsControllerProvider(widget.videoId));

    ref.listen(commentsControllerProvider(widget.videoId), (_, next) {
      final count = next.value?.length;
      if (count != null) widget.onCountChanged?.call(count);
    });

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.7,
        child: Column(
          children: [
            Text(l10n.commentsTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Expanded(
              child: comments.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) =>
                    Center(child: Text(AppFailure.from(e).message(l10n))),
                data: (list) {
                  final threads = buildThreads(list);
                  if (threads.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          l10n.commentsEmpty,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }
                  return ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      for (final t in threads) ...[
                        _CommentTile(
                          comment: t.comment,
                          onLike: () => _like(t.comment),
                          onReply: () => _startReply(t.comment),
                          onReport: () => _report(t.comment),
                          onDelete: () => _delete(t.comment),
                        ),
                        for (final r in t.replies)
                          Padding(
                            padding: const EdgeInsets.only(left: 44),
                            child: _CommentTile(
                              comment: r,
                              onLike: () => _like(r),
                              // Antworten auf Antworten gehen an den Thread
                              onReply: () => _startReply(t.comment),
                              onReport: () => _report(r),
                              onDelete: () => _delete(r),
                            ),
                          ),
                      ],
                    ],
                  );
                },
              ),
            ),
            const Divider(height: 1),
            if (_replyTo != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.commentsReplyTo(_replyTo!.authorName),
                        style: theme.textTheme.labelMedium,
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.actionCancel,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () => setState(() => _replyTo = null),
                    ),
                  ],
                ),
              ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('comment-input'),
                        controller: _input,
                        focusNode: _focus,
                        maxLength: 1000,
                        minLines: 1,
                        maxLines: 4,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText: l10n.commentsHint,
                          counterText: '',
                          border: const OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(24)),
                          ),
                          isDense: true,
                        ),
                      ),
                    ),
                    IconButton(
                      key: const Key('comment-send'),
                      tooltip: l10n.commentsSend,
                      onPressed: _input.text.trim().isEmpty || _sending
                          ? null
                          : _send,
                      icon: const Icon(Icons.send_rounded),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({
    required this.comment,
    required this.onLike,
    required this.onReply,
    required this.onReport,
    required this.onDelete,
  });

  final Comment comment;
  final VoidCallback onLike;
  final VoidCallback onReply;
  final VoidCallback onReport;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final c = comment;
    return Padding(
      key: Key('comment-${c.id}'),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProfileAvatar(
            name: c.authorName,
            avatarUrl: c.authorAvatarUrl,
            avatarPreset: c.authorAvatarPreset,
            radius: 16,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(c.authorName, style: theme.textTheme.labelLarge),
                    if (c.byCreator)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          l10n.commentsCreator,
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                    Text(
                      relativeTime(l10n, c.createdAt),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(c.body),
                TextButton(
                  key: Key('reply-${c.id}'),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: onReply,
                  child: Text(l10n.commentsReply),
                ),
              ],
            ),
          ),
          Column(
            children: [
              IconButton(
                key: Key('like-comment-${c.id}'),
                tooltip: l10n.commentsLike,
                visualDensity: VisualDensity.compact,
                onPressed: onLike,
                icon: Icon(
                  c.likedByMe ? Icons.favorite : Icons.favorite_border,
                  size: 18,
                  color: c.likedByMe ? theme.colorScheme.primary : null,
                ),
              ),
              if (c.likeCount > 0)
                Text('${c.likeCount}', style: theme.textTheme.labelSmall),
            ],
          ),
          PopupMenuButton<VoidCallback>(
            key: Key('comment-menu-${c.id}'),
            icon: const Icon(Icons.more_vert, size: 18),
            onSelected: (action) => action(),
            itemBuilder: (_) => [
              if (!c.isMine)
                PopupMenuItem(
                  value: onReport,
                  child: Text(l10n.commentsReport),
                ),
              if (c.canDelete)
                PopupMenuItem(
                  value: onDelete,
                  child: Text(l10n.commentsDelete),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
