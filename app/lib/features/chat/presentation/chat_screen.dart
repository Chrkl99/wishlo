import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/app_failure_message.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../../../core/widgets/snack.dart';
import '../../feed/presentation/sheets/report_sheet.dart';
import '../../gift_group/presentation/widgets/group_widgets.dart';
import '../../profile/presentation/my_profiles_controller.dart';
import '../data/chat_media_picker.dart';
import '../domain/chat.dart';
import 'chat_controller.dart';
import 'new_chat_sheet.dart';
import 'widgets/chat_widgets.dart';

class ChatScreen extends ConsumerWidget {
  const ChatScreen({required this.conversationId, super.key});

  final String conversationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final kid = ref.watch(activeProfileProvider)?.isChild ?? false;
    if (kid) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyState(icon: Icons.child_care, message: l10n.chatKidsNoChat),
      );
    }
    final async = ref.watch(chatControllerProvider(conversationId));
    return async.when(
      loading: () => Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) {
        final failure = AppFailure.from(e);
        return Scaffold(
          appBar: AppBar(),
          body: EmptyState(
            icon: failure is NotFoundFailure
                ? Icons.forum_outlined
                : Icons.cloud_off,
            message: failure is NotFoundFailure
                ? l10n.chatGone
                : failure.message(l10n),
            action: failure is NotFoundFailure
                ? null
                : TextButton(
                    onPressed: () =>
                        ref.invalidate(chatControllerProvider(conversationId)),
                    child: Text(l10n.actionRetry),
                  ),
          ),
        );
      },
      data: (state) => _ChatView(state: state),
    );
  }
}

class _ChatView extends ConsumerStatefulWidget {
  const _ChatView({required this.state});

  final ChatState state;

  @override
  ConsumerState<_ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends ConsumerState<_ChatView> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  ChatState get s => widget.state;
  Conversation get c => s.conversation;
  ChatController get _ctrl => ref.read(chatControllerProvider(c.id).notifier);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300) {
        _ctrl.loadMore().catchError((_) {});
      }
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, {String? success}) async {
    try {
      await action();
      if (success != null && mounted) showSnack(context, success);
    } catch (e) {
      if (mounted) showFailure(context, e);
    }
  }

  Future<void> _sendText() async {
    final text = _input.text;
    if (text.trim().isEmpty) return;
    _input.clear();
    setState(() {});
    await _run(() => _ctrl.sendText(text));
  }

  Future<void> _attach() async {
    final l10n = AppLocalizations.of(context);
    final choice = await showModalBottomSheet<(ChatMediaKind, bool)>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const Key('attach-photo'),
              leading: const Icon(Icons.photo_outlined),
              title: Text(l10n.chatAttachPhoto),
              onTap: () => Navigator.pop(context, (ChatMediaKind.image, false)),
            ),
            ListTile(
              key: const Key('attach-camera'),
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(l10n.chatAttachCamera),
              onTap: () => Navigator.pop(context, (ChatMediaKind.image, true)),
            ),
            ListTile(
              key: const Key('attach-video'),
              leading: const Icon(Icons.videocam_outlined),
              title: Text(l10n.chatAttachVideo),
              onTap: () => Navigator.pop(context, (ChatMediaKind.video, false)),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    final PickedChatMedia? media;
    try {
      media = await ref
          .read(chatMediaPickerProvider)
          .pick(choice.$1, camera: choice.$2);
    } catch (e) {
      if (mounted) showFailure(context, e);
      return;
    }
    if (media == null || !mounted) return;
    if (media.kind == ChatMediaKind.video &&
        (media.duration ?? Duration.zero) > ChatLimits.maxVideo) {
      showSnack(context, l10n.chatVideoTooLong);
      return;
    }
    final limit = media.kind == ChatMediaKind.image
        ? ChatLimits.maxImageBytes
        : ChatLimits.maxVideoBytes;
    if (media.sizeBytes > limit) {
      showSnack(context, l10n.chatFileTooLarge);
      return;
    }
    await _run(() => _ctrl.sendMedia(media!));
  }

  Future<void> _messageActions(ChatMessage m) async {
    final l10n = AppLocalizations.of(context);
    if (m.state == SendState.failed) {
      final retry = await showModalBottomSheet<bool>(
        context: context,
        showDragHandle: true,
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                key: const Key('msg-retry'),
                leading: const Icon(Icons.refresh),
                title: Text(l10n.chatRetry),
                onTap: () => Navigator.pop(context, true),
              ),
              ListTile(
                key: const Key('msg-discard'),
                leading: const Icon(Icons.delete_outline),
                title: Text(l10n.chatDiscard),
                onTap: () => Navigator.pop(context, false),
              ),
            ],
          ),
        ),
      );
      if (retry == true) {
        await _run(() => _ctrl.retry(m));
      } else if (retry == false) {
        _ctrl.discard(m);
      }
      return;
    }
    if (m.isLocal || m.deleted) return;
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (s.canWrite)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (final e in chatReactions)
                      IconButton(
                        key: Key('react-$e'),
                        onPressed: () => Navigator.pop(context, 'react:$e'),
                        icon: Text(e, style: const TextStyle(fontSize: 26)),
                      ),
                  ],
                ),
              ),
            if (m.body?.isNotEmpty ?? false)
              ListTile(
                key: const Key('msg-copy'),
                leading: const Icon(Icons.copy),
                title: Text(l10n.chatCopy),
                onTap: () => Navigator.pop(context, 'copy'),
              ),
            if (m.canDelete(clock.now()))
              ListTile(
                key: const Key('msg-delete'),
                leading: const Icon(Icons.delete_outline),
                title: Text(l10n.chatDelete),
                onTap: () => Navigator.pop(context, 'delete'),
              ),
            if (!m.isMine)
              ListTile(
                key: const Key('msg-report'),
                leading: const Icon(Icons.flag_outlined),
                title: Text(l10n.chatReportMessage),
                onTap: () => Navigator.pop(context, 'report'),
              ),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;
    if (action.startsWith('react:')) {
      await _run(() => _ctrl.react(m, action.substring(6)));
    } else if (action == 'copy') {
      await Clipboard.setData(ClipboardData(text: m.body ?? ''));
      if (mounted) showSnack(context, l10n.chatCopied);
    } else if (action == 'delete') {
      final ok = await confirmGroupAction(
        context,
        message: l10n.chatDeleteConfirm,
        confirm: l10n.chatDelete,
      );
      if (!ok || !mounted) return;
      try {
        await _ctrl.delete(m);
      } on ConflictFailure catch (e) {
        if (!mounted) return;
        if (e.hint == 'too_late') {
          showSnack(context, l10n.chatDeleteTooLate);
        } else {
          showFailure(context, e);
        }
      } catch (e) {
        if (mounted) showFailure(context, e);
      }
    } else if (action == 'report') {
      final reason = await askReportReason(context);
      if (reason == null || !mounted) return;
      await _run(
        () => _ctrl.reportMessage(m, reason.dbValue),
        success: l10n.chatReportThanks,
      );
    }
  }

  Future<void> _menu(String action) async {
    final l10n = AppLocalizations.of(context);
    final partner = c.partner;
    switch (action) {
      case 'mute':
        await _run(() => _ctrl.setMuted(!c.muted));
      case 'members':
        await showGroupSheet<void>(context, _MembersSheet(conversation: c));
      case 'rename':
        final title = await _askTitle(context, c.title ?? '');
        if (title != null) await _run(() => _ctrl.rename(title));
      case 'add':
        await NewChatSheet.show(
          context,
          excludeIds: {for (final m in c.members) m.id},
          onPicked: (ids) async {
            final n = await _ctrl.addMembers(ids);
            if (mounted) showSnack(context, l10n.chatMembersAdded(n));
          },
        );
      case 'group':
        if (c.giftGroup != null) {
          await context.push(AppRoutes.group(c.giftGroup!.id));
        }
      case 'block':
        if (partner == null) return;
        if (partner.blockedByMe) {
          await _run(() => _ctrl.unblock(partner.id));
        } else {
          final ok = await confirmGroupAction(
            context,
            message: l10n.chatBlockConfirm(partner.name),
            confirm: l10n.chatBlock,
          );
          if (ok) {
            await _run(
              () => _ctrl.block(partner.id),
              success: l10n.chatBlockedDone(partner.name),
            );
          }
        }
      case 'report':
        if (partner == null) return;
        final reason = await askReportReason(context);
        if (reason == null || !mounted) return;
        await _run(
          () => _ctrl.reportProfile(partner.id, reason.dbValue),
          success: l10n.chatReportThanks,
        );
      case 'leave':
        final ok = await confirmGroupAction(
          context,
          message: l10n.chatLeaveConfirm,
          confirm: c.isDirect ? l10n.chatLeaveDirect : l10n.chatLeave,
        );
        if (!ok || !mounted) return;
        final router = GoRouter.of(context);
        try {
          await _ctrl.leave();
          if (router.canPop()) {
            router.pop();
          } else {
            router.go(AppRoutes.chats);
          }
        } catch (e) {
          if (mounted) showFailure(context, e);
        }
    }
  }

  String? _subtitle(AppLocalizations l10n) {
    if (s.typing.isNotEmpty) {
      return s.typing.length == 1
          ? l10n.chatTyping(s.typing.values.single)
          : l10n.chatTypingMany;
    }
    if (c.muted) return l10n.chatMuted;
    if (c.type != ChatType.direct) return l10n.chatMembers(c.membersCount);
    return c.partner?.handle == null ? null : '@${c.partner!.handle}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final subtitle = _subtitle(l10n);
    final readId = lastReadOwnMessageId(s.messages, c.members);
    final group = c.type != ChatType.direct;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: InkWell(
          onTap: group ? () => _menu('members') : null,
          child: Row(
            children: [
              ConversationAvatar(conversation: c, radius: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      chatTitle(l10n, c),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        key: const Key('chat-subtitle'),
                        style: theme.textTheme.labelSmall,
                        maxLines: 1,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            key: const Key('chat-menu'),
            onSelected: _menu,
            itemBuilder: (context) => [
              PopupMenuItem(
                key: const Key('chat-mute'),
                value: 'mute',
                child: Text(c.muted ? l10n.chatUnmute : l10n.chatMute),
              ),
              if (group)
                PopupMenuItem(
                  key: const Key('chat-members'),
                  value: 'members',
                  child: Text(l10n.chatShowMembers),
                ),
              if (c.type == ChatType.group) ...[
                PopupMenuItem(
                  key: const Key('chat-rename'),
                  value: 'rename',
                  child: Text(l10n.chatRename),
                ),
                PopupMenuItem(
                  key: const Key('chat-add'),
                  value: 'add',
                  child: Text(l10n.chatAddMembers),
                ),
              ],
              if (c.type == ChatType.giftGroup)
                PopupMenuItem(
                  key: const Key('chat-open-group'),
                  value: 'group',
                  child: Text(l10n.chatOpenGroup),
                ),
              if (c.isDirect && c.partner != null) ...[
                PopupMenuItem(
                  key: const Key('chat-block'),
                  value: 'block',
                  child: Text(
                    c.partner!.blockedByMe ? l10n.chatUnblock : l10n.chatBlock,
                  ),
                ),
                PopupMenuItem(
                  key: const Key('chat-report-profile'),
                  value: 'report',
                  child: Text(l10n.chatReportProfile),
                ),
              ],
              if (c.type != ChatType.giftGroup)
                PopupMenuItem(
                  key: const Key('chat-leave'),
                  value: 'leave',
                  child: Text(
                    c.isDirect ? l10n.chatLeaveDirect : l10n.chatLeave,
                  ),
                ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (c.type == ChatType.giftGroup && c.giftGroup != null)
            _Banner(
              key: const Key('chat-gift-banner'),
              icon: Icons.lock_outline,
              text: l10n.chatGiftSecret(c.giftGroup!.recipientName),
              action: TextButton(
                onPressed: () => _menu('group'),
                child: Text(l10n.chatOpenGroup),
              ),
            ),
          if (c.request == ChatRequest.outgoing)
            _Banner(
              key: const Key('chat-request-outgoing'),
              icon: Icons.mark_email_unread_outlined,
              text: l10n.chatRequestOutgoing(
                c.partner?.name ?? '',
                (ChatLimits.requestMessages -
                        s.messages.where((m) => m.isMine && !m.deleted).length)
                    .clamp(0, ChatLimits.requestMessages),
              ),
            ),
          Expanded(
            child: s.messages.isEmpty
                ? Center(child: Text(l10n.chatNoMessages))
                : ListView.builder(
                    key: const Key('chat-messages'),
                    controller: _scroll,
                    reverse: true,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: s.messages.length + (s.loadingMore ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (i >= s.messages.length) {
                        return const Padding(
                          padding: EdgeInsets.all(12),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      final m = s.messages[i];
                      final older = i + 1 < s.messages.length
                          ? s.messages[i + 1]
                          : null;
                      final showSender =
                          group &&
                          (older == null || older.sender?.id != m.sender?.id);
                      String? readLabel;
                      if (m.id == readId) {
                        final n = readCount(m, c.members);
                        readLabel = c.isDirect
                            ? l10n.chatRead
                            : l10n.chatReadBy(n);
                      }
                      return MessageBubble(
                        key: ValueKey(m.clientId ?? m.id),
                        message: m,
                        showSender: showSender,
                        readLabel: readLabel,
                        onLongPress: () => _messageActions(m),
                        onTap: m.state == SendState.failed
                            ? () => _messageActions(m)
                            : null,
                        onReactionTap: s.canWrite
                            ? (emoji) => _run(() => _ctrl.react(m, emoji))
                            : null,
                      );
                    },
                  ),
          ),
          if (c.request == ChatRequest.incoming)
            _RequestBar(conversation: c, onRun: _run)
          else if (c.blocked)
            _Banner(
              key: const Key('chat-blocked'),
              icon: Icons.block,
              text: c.partner!.blockedByMe
                  ? l10n.chatBlockedByMe(c.partner!.name)
                  : l10n.chatBlockedOther,
              action: c.partner!.blockedByMe
                  ? TextButton(
                      key: const Key('chat-unblock'),
                      onPressed: () => _menu('block'),
                      child: Text(l10n.chatUnblock),
                    )
                  : null,
            )
          else if (s.canWrite)
            _Composer(
              controller: _input,
              onChanged: (_) {
                setState(() {});
                _ctrl.typing();
              },
              onSend: _sendText,
              onAttach: _attach,
            ),
        ],
      ),
    );
  }
}

Future<String?> _askTitle(BuildContext context, String current) {
  final l10n = AppLocalizations.of(context);
  final controller = TextEditingController(text: current);
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.chatRenameTitle),
      content: TextField(
        key: const Key('chat-rename-field'),
        controller: controller,
        autofocus: true,
        maxLength: 80,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          key: const Key('chat-rename-save'),
          onPressed: () {
            final t = controller.text.trim();
            if (t.isNotEmpty) Navigator.pop(context, t);
          },
          child: Text(l10n.actionSave),
        ),
      ],
    ),
  ).whenComplete(controller.dispose);
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.icon,
    required this.text,
    this.action,
    super.key,
  });

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerHigh,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
            children: [
              Icon(icon, size: 20, color: scheme.primary),
              const SizedBox(width: 10),
              Expanded(child: Text(text)),
              ?action,
            ],
          ),
        ),
      ),
    );
  }
}

class _RequestBar extends ConsumerWidget {
  const _RequestBar({required this.conversation, required this.onRun});

  final Conversation conversation;
  final Future<void> Function(Future<void> Function() action, {String? success})
  onRun;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final ctrl = ref.read(chatControllerProvider(conversation.id).notifier);
    final name = conversation.partner?.name ?? '';
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.chatRequestIncoming(name),
                key: const Key('chat-request-incoming'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('chat-decline'),
                      onPressed: () async {
                        final router = GoRouter.of(context);
                        await onRun(() async {
                          await ctrl.respond(accept: false);
                          if (router.canPop()) router.pop();
                        });
                      },
                      child: Text(l10n.chatRequestDecline),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      key: const Key('chat-accept'),
                      onPressed: () => onRun(() => ctrl.respond(accept: true)),
                      child: Text(l10n.chatRequestAccept),
                    ),
                  ),
                ],
              ),
              if (conversation.partner != null)
                TextButton.icon(
                  key: const Key('chat-request-block'),
                  onPressed: () => onRun(
                    () => ctrl.block(conversation.partner!.id),
                    success: l10n.chatBlockedDone(name),
                  ),
                  icon: const Icon(Icons.block),
                  label: Text(l10n.chatBlock),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.onChanged,
    required this.onSend,
    required this.onAttach,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;
  final VoidCallback onAttach;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hasText = controller.text.trim().isNotEmpty;
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 8, 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              IconButton(
                key: const Key('chat-attach'),
                tooltip: l10n.chatAttach,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                onPressed: onAttach,
              ),
              Expanded(
                child: TextField(
                  key: const Key('chat-input'),
                  controller: controller,
                  onChanged: onChanged,
                  minLines: 1,
                  maxLines: 5,
                  maxLength: ChatLimits.maxText,
                  buildCounter: (
                    _, {
                    required currentLength,
                    required isFocused,
                    maxLength,
                  }) => null,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: l10n.chatInputHint,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filled(
                key: const Key('chat-send'),
                tooltip: l10n.chatSend,
                onPressed: hasText ? onSend : null,
                icon: const Icon(Icons.send),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MembersSheet extends StatelessWidget {
  const _MembersSheet({required this.conversation});

  final Conversation conversation;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text(
            l10n.chatShowMembers,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        for (final m in conversation.members)
          ListTile(
            leading: ProfileAvatar(
              name: m.name,
              avatarUrl: m.avatarUrl,
              avatarPreset: m.avatarPreset,
            ),
            title: Text(m.isMe ? '${m.name} (${l10n.chatYou})' : m.name),
            onTap: m.isMe
                ? null
                : () {
                    Navigator.pop(context);
                    unawaited(context.push(AppRoutes.person(m.id)));
                  },
          ),
        const SizedBox(height: 16),
      ],
    );
  }
}
