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
          icon: item.liked
              ? Icons.favorite_rounded
              : Icons.favorite_border_rounded,
          label: item.likeCount > 0 ? '${item.likeCount}' : null,
          tooltip: l10n.actionLike,
          color: item.liked ? accent : Colors.white,
          onTap: onLike,
        ),
        if (!kidMode)
          _RailButton(
            key: const Key('action-comments'),
            icon: Icons.mode_comment_outlined,
            label: item.commentCount > 0 ? '${item.commentCount}' : null,
            tooltip: l10n.actionComments,
            onTap: onComments,
          ),
        _RailButton(
          key: const Key('action-gift'),
          icon: giftActive ? Icons.redeem_rounded : Icons.redeem_outlined,
          tooltip: l10n.feedGiftMenu,
          color: giftActive ? accent : Colors.white,
          onTap: onGift,
        ),
        // Nur in der App senden; "Link teilen" steckt im "…"-Menü
        if (!kidMode)
          _RailButton(
            key: const Key('action-share'),
            icon: Icons.send_rounded,
            tooltip: l10n.feedSendToFriends,
            onTap: onShare,
          ),
        _RailButton(
          key: const Key('action-more'),
          icon: Icons.more_horiz_rounded,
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
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Freistehende Symbole mit weichem Schatten statt Kreisen
              Icon(
                icon,
                color: color,
                size: 29,
                shadows: const [
                  Shadow(color: Color(0x66000000), blurRadius: 10),
                ],
              ),
              if (label != null) ...[
                const SizedBox(height: 3),
                Text(
                  label!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    shadows: const [
                      Shadow(color: Color(0x80000000), blurRadius: 6),
                    ],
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
