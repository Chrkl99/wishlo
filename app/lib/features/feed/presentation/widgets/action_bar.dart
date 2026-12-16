import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/generated/app_localizations.dart';
import '../../domain/feed_item.dart';

/// Rechte Leiste, nur Symbole: Gefällt mir (mit Zahl), Kommentare (mit
/// Zahl), Geschenk-Menü (Als Idee für… / Hab ich schon), Teilen und "⋯"
/// (Merken, Nicht mein Ding, Melden). Kinderprofil: ohne Kommentare.
class FeedSideRail extends StatelessWidget {
  const FeedSideRail({
    required this.item,
    required this.kidMode,
    required this.onLike,
    required this.onComments,
    required this.onGift,
    required this.onShare,
    required this.onMore,
    super.key,
  });

  final FeedItem item;
  final bool kidMode;
  final VoidCallback onLike;
  final VoidCallback onComments;
  final VoidCallback onGift;
  final VoidCallback onShare;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accent = Theme.of(context).colorScheme.secondary;
    final giftActive = item.wished || item.earmarked || item.owned;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RailButton(
          key: const Key('action-like'),
          icon: item.liked ? Icons.favorite : Icons.favorite_border,
          label: item.likeCount > 0 ? '${item.likeCount}' : null,
          tooltip: l10n.actionLike,
          color: item.liked ? accent : Colors.white,
          onTap: onLike,
        ),
        if (!kidMode)
          _RailButton(
            key: const Key('action-comments'),
            icon: Icons.chat_bubble_outline,
            label: item.commentCount > 0 ? '${item.commentCount}' : null,
            tooltip: l10n.actionComments,
            onTap: onComments,
          ),
        _RailButton(
          key: const Key('action-gift'),
          icon: giftActive ? Icons.card_giftcard : Icons.card_giftcard_outlined,
          tooltip: l10n.feedGiftMenu,
          color: giftActive ? accent : Colors.white,
          onTap: onGift,
        ),
        // Nur in der App senden; "Link teilen" steckt im "…"-Menü
        if (!kidMode)
          _RailButton(
            key: const Key('action-share'),
            icon: Icons.send_outlined,
            tooltip: l10n.feedSendToFriends,
            onTap: onShare,
          ),
        _RailButton(
          key: const Key('action-more'),
          icon: Icons.more_horiz,
          tooltip: l10n.actionMore,
          onTap: onMore,
        ),
      ],
    );
  }
}

class _RailButton extends StatelessWidget {
  const _RailButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.label,
    this.color = Colors.white,
    super.key,
  });

  final IconData icon;

  /// Nur Zahlen (Likes, Kommentare); sonst ohne Text.
  final String? label;
  final String tooltip;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: SizedBox(
        width: 56,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: Colors.black38,
                  shape: BoxShape.circle,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(icon, color: color, size: 24),
                ),
              ),
              if (label != null) ...[
                const SizedBox(height: 2),
                Text(
                  label!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Colors.white,
                    shadows: const [Shadow(blurRadius: 4)],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
