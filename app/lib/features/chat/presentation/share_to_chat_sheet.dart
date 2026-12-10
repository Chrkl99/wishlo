import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure_message.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/widgets/snack.dart';
import '../domain/chat.dart';
import 'chat_controller.dart';
import 'widgets/chat_widgets.dart';

/// Feed-Video oder Produkt als Karte in einen Chat senden.
class ShareToChatSheet extends ConsumerStatefulWidget {
  const ShareToChatSheet({this.videoId, this.productId, super.key})
    : assert(videoId != null || productId != null);

  final String? videoId;
  final String? productId;

  /// true, wenn gesendet wurde.
  static Future<bool> show(
    BuildContext context, {
    String? videoId,
    String? productId,
  }) async =>
      await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) =>
            ShareToChatSheet(videoId: videoId, productId: productId),
      ) ??
      false;

  @override
  ConsumerState<ShareToChatSheet> createState() => _ShareToChatSheetState();
}

class _ShareToChatSheetState extends ConsumerState<ShareToChatSheet> {
  String? _sending;

  Future<void> _send(Conversation c) async {
    final l10n = AppLocalizations.of(context);
    final title = chatTitle(l10n, c);
    setState(() => _sending = c.id);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(chatActionsProvider.notifier)
          .share(c.id, videoId: widget.videoId, productId: widget.productId);
      navigator.pop(true);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.chatShareSent(title))));
    } catch (e) {
      if (mounted) {
        setState(() => _sending = null);
        showFailure(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(conversationsProvider);
    // Nur Chats, in die ich gerade schreiben kann
    final list = (async.value ?? const <Conversation>[])
        .where((c) => !c.blocked && c.request != ChatRequest.incoming)
        .toList();
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.6,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              l10n.chatShareTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          Expanded(
            child: async.isLoading && async.value == null
                ? const Center(child: CircularProgressIndicator())
                : list.isEmpty
                ? Center(child: Text(l10n.chatShareNone))
                : ListView(
                    children: [
                      for (final c in list)
                        ListTile(
                          key: Key('share-chat-${c.id}'),
                          enabled: _sending == null,
                          leading: ConversationAvatar(conversation: c),
                          title: Text(chatTitle(l10n, c)),
                          trailing: _sending == c.id
                              ? const SizedBox.square(
                                  dimension: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.send_outlined),
                          onTap: () => _send(c),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Teilen-Auswahl: in einen Chat oder über das System teilen.
enum ShareTarget { chat, elsewhere }

Future<ShareTarget?> askShareTarget(BuildContext context) =>
    showModalBottomSheet<ShareTarget>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                key: const Key('share-to-chat'),
                leading: const Icon(Icons.forum_outlined),
                title: Text(l10n.shareToChat),
                onTap: () => Navigator.pop(context, ShareTarget.chat),
              ),
              ListTile(
                key: const Key('share-elsewhere'),
                leading: const Icon(Icons.ios_share),
                title: Text(l10n.shareElsewhere),
                onTap: () => Navigator.pop(context, ShareTarget.elsewhere),
              ),
            ],
          ),
        );
      },
    );

/// Kurzer Hinweis, wenn ein Kinderprofil teilen will (kein Chat).
void showNoChatForKids(BuildContext context) =>
    showSnack(context, AppLocalizations.of(context).chatKidsNoChat);
