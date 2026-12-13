import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/generated/app_localizations.dart';
import '../../domain/feed_item.dart';

/// Rechte Leiste: Reaktionen auf das Video selbst (Gefällt mir, Kommentare,
/// Merken, Teilen) und ganz unten unauffällig "⋯" für Melden.
/// Kinderprofil: ohne Kommentare.
class FeedSideRail extends StatelessWidget {
  const FeedSideRail({
    required this.item,
    required this.kidMode,
    required this.onLike,
    required this.onComments,
    required this.onSave,
    required this.onSaveLongPress,
    required this.onShare,
    required this.onMore,
    super.key,
  });

  final FeedItem item;
  final bool kidMode;
  final VoidCallback onLike;
  final VoidCallback onComments;
  final VoidCallback onSave;
  final VoidCallback onSaveLongPress;
  final VoidCallback onShare;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accent = Theme.of(context).colorScheme.secondary;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RailButton(
          key: const Key('action-like'),
          icon: item.liked ? Icons.favorite : Icons.favorite_border,
          label: '${item.likeCount}',
          tooltip: l10n.actionLike,
          color: item.liked ? accent : Colors.white,
          onTap: onLike,
        ),
        if (!kidMode)
          _RailButton(
            key: const Key('action-comments'),
            icon: Icons.chat_bubble_outline,
            label: '${item.commentCount}',
            tooltip: l10n.actionComments,
            onTap: onComments,
          ),
        _RailButton(
          key: const Key('action-save'),
          icon: item.saved ? Icons.bookmark : Icons.bookmark_border,
          label: l10n.actionSaveVideo,
          tooltip: l10n.actionSaveVideo,
          color: item.saved ? accent : Colors.white,
          onTap: onSave,
          onLongPress: onSaveLongPress,
        ),
        _RailButton(
          key: const Key('action-share'),
          icon: Icons.ios_share,
          label: l10n.actionShare,
          tooltip: l10n.actionShare,
          onTap: onShare,
        ),
        IconButton(
          key: const Key('action-more'),
          tooltip: l10n.actionMore,
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.more_horiz, color: Colors.white70),
          onPressed: onMore,
        ),
      ],
    );
  }
}

class _RailButton extends StatelessWidget {
  const _RailButton({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onTap,
    this.onLongPress,
    this.color = Colors.white,
    super.key,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Color? color;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      onLongPress: onLongPress,
      child: SizedBox(
        width: 60,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: Colors.black38,
                  shape: BoxShape.circle,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(9),
                  child: Icon(icon, color: color, size: 26),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Colors.white,
                  shadows: const [Shadow(blurRadius: 4)],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Untere Leiste: was das Geschenk für mich bzw. andere bedeutet.
/// Kinderprofil: ohne "Für wen?".
class FeedGiftBar extends StatelessWidget {
  const FeedGiftBar({
    required this.item,
    required this.kidMode,
    required this.onWish,
    required this.onEarmark,
    required this.onOwned,
    this.forName,
    super.key,
  });

  final FeedItem item;
  final bool kidMode;

  /// Gesetzt, wenn ich für jemanden ohne App entdecke (z. B. Mama).
  final String? forName;
  final VoidCallback onWish;
  final VoidCallback onEarmark;
  final VoidCallback onOwned;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        _GiftButton(
          key: const Key('action-wish'),
          icon: item.wished ? Icons.redeem : Icons.redeem_outlined,
          label: forName != null
              ? l10n.contactTabLikes(forName!)
              : l10n.actionWish,
          active: item.wished,
          onTap: onWish,
        ),
        if (!kidMode) ...[
          const SizedBox(width: 6),
          _GiftButton(
            key: const Key('action-earmark'),
            icon: item.earmarked
                ? Icons.card_giftcard
                : Icons.card_giftcard_outlined,
            label: l10n.actionEarmarkShort,
            active: item.earmarked,
            onTap: onEarmark,
          ),
        ],
        const SizedBox(width: 6),
        _GiftButton(
          key: const Key('action-owned'),
          icon: item.owned ? Icons.inventory_2 : Icons.inventory_2_outlined,
          label: forName != null
              ? l10n.contactTabOwned(forName!)
              : l10n.actionOwnedLong,
          active: item.owned,
          onTap: onOwned,
        ),
      ],
    );
  }
}

class _GiftButton extends StatelessWidget {
  const _GiftButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = active ? scheme.onSecondary : Colors.white;
    return Expanded(
      child: Material(
        color: active ? scheme.secondary : Colors.black54,
        shape: StadiumBorder(
          side: BorderSide(color: active ? scheme.secondary : Colors.white24),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: fg, size: 18),
                  const SizedBox(width: 4),
                  // Lieber etwas kleiner als abgeschnitten
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: fg, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
