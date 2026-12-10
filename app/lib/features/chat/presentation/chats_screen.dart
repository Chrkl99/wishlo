import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/app_failure_message.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/widgets/empty_state.dart';
import '../../profile/presentation/my_profiles_controller.dart';
import '../domain/chat.dart';
import 'chat_controller.dart';
import 'new_chat_sheet.dart';
import 'widgets/chat_widgets.dart';

/// Tab „Chats“: Anfragen oben, dann alle Chats nach letzter Aktivität.
class ChatsScreen extends ConsumerWidget {
  const ChatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final kid = ref.watch(activeProfileProvider)?.isChild ?? false;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.chatsTitle),
        actions: [
          if (!kid)
            IconButton(
              key: const Key('chat-new'),
              tooltip: l10n.chatsNew,
              icon: const Icon(Icons.edit_square),
              onPressed: () => NewChatSheet.show(context),
            ),
        ],
      ),
      body: kid
          ? EmptyState(icon: Icons.child_care, message: l10n.chatKidsNoChat)
          : const _ChatList(),
    );
  }
}

class _ChatList extends ConsumerWidget {
  const _ChatList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(conversationsProvider);
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => EmptyState(
        icon: Icons.cloud_off,
        message: AppFailure.from(e).message(l10n),
        action: TextButton(
          onPressed: () => ref.invalidate(conversationsProvider),
          child: Text(l10n.actionRetry),
        ),
      ),
      data: (list) {
        if (list.isEmpty) {
          return EmptyState(
            icon: Icons.forum_outlined,
            message: l10n.chatsEmpty,
            action: FilledButton.tonalIcon(
              onPressed: () => NewChatSheet.show(context),
              icon: const Icon(Icons.edit_square),
              label: Text(l10n.chatsNew),
            ),
          );
        }
        final requests = list
            .where((c) => c.request == ChatRequest.incoming)
            .toList();
        final rest = list
            .where((c) => c.request != ChatRequest.incoming)
            .toList();
        return RefreshIndicator(
          onRefresh: () => ref.refresh(conversationsProvider.future),
          child: ListView(
            key: const Key('chat-list'),
            children: [
              if (requests.isNotEmpty) ...[
                _Header(l10n.chatsRequests),
                for (final c in requests) ConversationTile(conversation: c),
                const Divider(),
              ],
              for (final c in rest) ConversationTile(conversation: c),
            ],
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );
}

class ConversationTile extends StatelessWidget {
  const ConversationTile({required this.conversation, this.onTap, super.key});

  final Conversation conversation;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final c = conversation;
    final unread = c.unread > 0;
    return ListTile(
      key: Key('chat-tile-${c.id}'),
      leading: ConversationAvatar(conversation: c),
      title: Row(
        children: [
          Flexible(
            child: Text(
              chatTitle(l10n, c),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: unread
                  ? const TextStyle(fontWeight: FontWeight.w700)
                  : null,
            ),
          ),
          if (c.muted) ...[
            const SizedBox(width: 4),
            Icon(
              Icons.notifications_off_outlined,
              size: 16,
              color: theme.colorScheme.outline,
            ),
          ],
        ],
      ),
      subtitle: Text(
        c.request == ChatRequest.incoming
            ? '${l10n.chatRequestBadge} · ${lastMessagePreview(l10n, c)}'
            : lastMessagePreview(l10n, c),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: unread ? TextStyle(color: theme.colorScheme.onSurface) : null,
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            chatTime(context, c.activityAt),
            style: theme.textTheme.labelSmall,
          ),
          if (unread) ...[
            const SizedBox(height: 4),
            UnreadBadge(c.unread, muted: c.muted),
          ],
        ],
      ),
      onTap: onTap ?? () => context.push(AppRoutes.chat(c.id)),
    );
  }
}
