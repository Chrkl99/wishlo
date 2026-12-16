import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/format/money.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../../core/widgets/profile_avatar.dart';
import '../../../prices/presentation/offers_sheet.dart';
import '../../data/chat_repository.dart';
import '../../domain/chat.dart';
import '../chat_video_screen.dart';

String chatTitle(AppLocalizations l10n, Conversation c) => switch (c.type) {
  ChatType.direct => c.partner?.name ?? c.title ?? '',
  ChatType.group =>
    (c.title?.isNotEmpty ?? false) ? c.title! : l10n.chatGroupFallback,
  ChatType.giftGroup =>
    (c.giftGroup?.title.isNotEmpty ?? false)
        ? c.giftGroup!.title
        : l10n.chatGiftFor(c.giftGroup?.recipientName ?? ''),
};

String messageTypeLabel(AppLocalizations l10n, MessageType type) =>
    switch (type) {
      MessageType.text => '',
      MessageType.image => l10n.chatPreviewImage,
      MessageType.video => l10n.chatPreviewVideo,
      MessageType.sharedVideo => l10n.chatPreviewSharedVideo,
      MessageType.sharedProduct => l10n.chatPreviewSharedProduct,
    };

/// Zweite Zeile in der Chatliste.
String lastMessagePreview(AppLocalizations l10n, Conversation c) {
  final m = c.lastMessage;
  if (m == null) return l10n.chatNoMessages;
  if (m.deleted) return l10n.chatPreviewDeleted;
  final text = (m.preview?.isNotEmpty ?? false)
      ? m.preview!
      : messageTypeLabel(l10n, m.type);
  if (m.isMine) return l10n.chatPreviewSender(l10n.chatYou, text);
  if (c.type != ChatType.direct && m.senderName != null) {
    return l10n.chatPreviewSender(m.senderName!, text);
  }
  return text;
}

/// Uhrzeit heute, sonst Datum.
String chatTime(BuildContext context, DateTime time, {DateTime? now}) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  final today = now ?? DateTime.now();
  final sameDay =
      time.year == today.year &&
      time.month == today.month &&
      time.day == today.day;
  return sameDay
      ? DateFormat.Hm(locale).format(time)
      : DateFormat.Md(locale).format(time);
}

class ConversationAvatar extends StatelessWidget {
  const ConversationAvatar({
    required this.conversation,
    this.radius = 24,
    super.key,
  });

  final Conversation conversation;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = conversation;
    if (c.type == ChatType.direct && c.partner != null) {
      return ProfileAvatar(
        name: c.partner!.name,
        avatarUrl: c.partner!.avatarUrl,
        avatarPreset: c.partner!.avatarPreset,
        radius: radius,
      );
    }
    final gift = c.type == ChatType.giftGroup;
    return CircleAvatar(
      radius: radius,
      backgroundColor: gift
          ? scheme.tertiaryContainer
          : scheme.secondaryContainer,
      foregroundColor: gift
          ? scheme.onTertiaryContainer
          : scheme.onSecondaryContainer,
      child: Icon(gift ? Icons.redeem : Icons.forum_outlined, size: radius),
    );
  }
}

class UnreadBadge extends StatelessWidget {
  const UnreadBadge(this.count, {this.muted = false, super.key});

  final int count;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minWidth: 22),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: muted ? scheme.outline : scheme.primary,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: scheme.onPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Eine Nachricht. Eigene rechts, andere links mit Name (in Gruppen).
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    required this.message,
    required this.showSender,
    this.readLabel,
    this.onLongPress,
    this.onTap,
    this.onReactionTap,
    super.key,
  });

  final ChatMessage message;
  final bool showSender;

  /// „Gelesen“ unter der neuesten gelesenen eigenen Nachricht.
  final String? readLabel;
  final VoidCallback? onLongPress;
  final VoidCallback? onTap;
  final ValueChanged<String>? onReactionTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final m = message;
    final mine = m.isMine;
    final bg = m.deleted
        ? scheme.surfaceContainerHighest
        : mine
        // Eigene Nachrichten in Tinte, fremde hell – klarer Kontrast
        ? (m.type == MessageType.text
              ? scheme.primary
              : scheme.surfaceContainerHigh)
        : scheme.surfaceContainerHigh;
    final fg = mine && !m.deleted && m.type == MessageType.text
        ? scheme.onPrimary
        : scheme.onSurface;
    final radius = BorderRadius.only(
      topLeft: const Radius.circular(18),
      topRight: const Radius.circular(18),
      bottomLeft: Radius.circular(mine ? 18 : 6),
      bottomRight: Radius.circular(mine ? 6 : 18),
    );

    final content = <Widget>[];
    if (m.deleted) {
      content.add(
        Text(
          l10n.chatDeleted,
          style: TextStyle(color: fg, fontStyle: FontStyle.italic),
        ),
      );
    } else {
      switch (m.type) {
        case MessageType.image:
        case MessageType.video:
          content.add(ChatMediaView(message: m));
        case MessageType.sharedVideo:
          if (m.sharedVideo != null) {
            content.add(SharedVideoCard(video: m.sharedVideo!));
          }
        case MessageType.sharedProduct:
          if (m.sharedProduct != null) {
            content.add(SharedProductCard(product: m.sharedProduct!));
          }
        case MessageType.text:
          break;
      }
      if (m.body?.isNotEmpty ?? false) {
        if (content.isNotEmpty) content.add(const SizedBox(height: 6));
        content.add(
          Text(m.body!, style: theme.textTheme.bodyLarge?.copyWith(color: fg)),
        );
      }
    }

    final status = switch (m.state) {
      SendState.sending => l10n.chatSending,
      SendState.failed => l10n.chatFailed,
      SendState.sent => chatTime(context, m.createdAt),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: Column(
        crossAxisAlignment: mine
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          if (showSender && !mine && m.sender != null)
            Padding(
              padding: const EdgeInsets.only(left: 12, bottom: 2),
              child: Text(
                m.sender!.name,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.primary,
                ),
              ),
            ),
          GestureDetector(
            key: Key('msg-${m.id}'),
            onLongPress: onLongPress,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * 0.78,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: radius,
                  border: m.state == SendState.failed
                      ? Border.all(color: scheme.error)
                      : null,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ...content,
                      const SizedBox(height: 2),
                      Text(
                        status,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: m.state == SendState.failed
                              ? scheme.error
                              : fg.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (m.reactions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Wrap(
                spacing: 4,
                children: [
                  for (final r in m.reactions)
                    InkWell(
                      key: Key('reaction-${m.id}-${r.emoji}'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: onReactionTap == null
                          ? null
                          : () => onReactionTap!(r.emoji),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: r.mine
                              ? scheme.secondaryContainer
                              : scheme.surfaceContainer,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: Text(
                          r.count > 1 ? '${r.emoji} ${r.count}' : r.emoji,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (readLabel != null)
            Padding(
              padding: const EdgeInsets.only(top: 2, right: 4),
              child: Text(
                readLabel!,
                key: const Key('chat-read'),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.outline,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Signierte Adresse für private Chat-Medien (1 h gültig, zwischengespeichert).
final chatMediaUrlProvider = FutureProvider.autoDispose.family<String, String>(
  (ref, path) => ref.watch(chatRepositoryProvider).mediaUrl(path),
);

class ChatMediaView extends ConsumerWidget {
  const ChatMediaView({required this.message, super.key});

  final ChatMessage message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final ratio = (message.aspectRatio ?? 4 / 3).clamp(0.5, 2.0);
    final path = message.mediaPath;
    Widget child;
    if (path == null) {
      // Noch im Upload
      child = const Center(child: CircularProgressIndicator());
    } else {
      final url = ref.watch(chatMediaUrlProvider(path));
      child = url.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(l10n.chatMediaError)),
        data: (u) => message.type == MessageType.image
            ? Image.network(
                u,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    Center(child: Text(l10n.chatMediaError)),
              )
            : InkWell(
                key: Key('chat-video-${message.id}'),
                onTap: () => ChatVideoScreen.open(context, Uri.parse(u)),
                child: ColoredBox(
                  color: Colors.black,
                  child: Center(
                    child: Icon(
                      Icons.play_circle_fill,
                      size: 56,
                      color: scheme.surface,
                    ),
                  ),
                ),
              ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 240,
        child: AspectRatio(
          aspectRatio: ratio,
          child: ColoredBox(
            color: scheme.surfaceContainerHighest,
            child: child,
          ),
        ),
      ),
    );
  }
}

class SharedVideoCard extends ConsumerWidget {
  const SharedVideoCard({required this.video, super.key});

  final SharedVideo video;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    if (!video.available) {
      return Text(
        l10n.chatVideoUnavailable,
        style: const TextStyle(fontStyle: FontStyle.italic),
      );
    }
    return SizedBox(
      width: 240,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            key: Key('shared-video-${video.id}'),
            onTap: () =>
                ChatVideoScreen.openPlayback(context, ref, video.playbackId),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: 3 / 4,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (video.thumbnailUrl != null)
                      Image.network(
                        video.thumbnailUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const ColoredBox(color: Colors.black26),
                      )
                    else
                      const ColoredBox(color: Colors.black26),
                    const Center(
                      child: Icon(
                        Icons.play_circle_fill,
                        size: 52,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (video.productTitle != null) ...[
            const SizedBox(height: 6),
            Text(video.productTitle!, style: theme.textTheme.titleSmall),
          ],
          if (video.caption?.isNotEmpty ?? false)
            Text(video.caption!, maxLines: 2, overflow: TextOverflow.ellipsis),
          if (video.productId != null)
            TextButton.icon(
              onPressed: () => OffersSheet.show(
                context,
                productId: video.productId!,
                productTitle: video.productTitle ?? '',
              ),
              icon: const Icon(Icons.local_offer_outlined),
              label: Text(l10n.chatCompare),
            ),
        ],
      ),
    );
  }
}

class SharedProductCard extends StatelessWidget {
  const SharedProductCard({required this.product, super.key});

  final SharedProduct product;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return SizedBox(
      width: 240,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (product.imageUrl != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: 1,
                child: ColoredBox(
                  color: Colors.white,
                  child: Image.network(
                    product.imageUrl!,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) =>
                        const Icon(Icons.card_giftcard, size: 48),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 6),
          if (product.brand != null)
            Text(product.brand!, style: theme.textTheme.labelMedium),
          Text(product.title, style: theme.textTheme.titleSmall),
          if (product.priceFromCents != null)
            Text(
              l10n.chatProductPriceFrom(
                formatCents(product.priceFromCents!, locale: locale),
              ),
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          TextButton.icon(
            key: Key('shared-product-${product.id}'),
            onPressed: () => OffersSheet.show(
              context,
              productId: product.id,
              productTitle: product.title,
            ),
            icon: const Icon(Icons.local_offer_outlined),
            label: Text(l10n.chatCompare),
          ),
        ],
      ),
    );
  }
}
