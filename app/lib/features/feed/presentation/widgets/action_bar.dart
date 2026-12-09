import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/generated/app_localizations.dart';
import '../../domain/feed_item.dart';

/// Aktionen als waagerechte Leiste unter der Produktkarte (eigenes Muster,
/// keine Seitenleiste). Kinderprofil: ohne Kommentare und Vormerken.
class FeedActionBar extends StatelessWidget {
  const FeedActionBar({
    required this.item,
    required this.kidMode,
    required this.onLike,
    required this.onOwned,
    required this.onSave,
    required this.onSaveLongPress,
    required this.onEarmark,
    required this.onComments,
    required this.onShare,
    super.key,
  });

  final FeedItem item;
  final bool kidMode;
  final VoidCallback onLike;
  final VoidCallback onOwned;
  final VoidCallback onSave;
  final VoidCallback onSaveLongPress;
  final VoidCallback onEarmark;
  final VoidCallback onComments;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accent = Theme.of(context).colorScheme.secondary;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          children: [
            _ActionButton(
              key: const Key('action-like'),
              icon: item.liked ? Icons.favorite : Icons.favorite_border,
              label: item.likeCount > 0 ? '${item.likeCount}' : l10n.actionLike,
              tooltip: l10n.actionLike,
              active: item.liked,
              activeColor: accent,
              onTap: onLike,
            ),
            _ActionButton(
              key: const Key('action-owned'),
              icon: item.owned ? Icons.inventory_2 : Icons.inventory_2_outlined,
              label: l10n.actionOwned,
              tooltip: l10n.feedMenuOwned,
              active: item.owned,
              activeColor: accent,
              onTap: onOwned,
            ),
            _ActionButton(
              key: const Key('action-save'),
              icon: item.saved ? Icons.bookmark : Icons.bookmark_border,
              label: l10n.actionSaveVideo,
              tooltip: l10n.actionSaveVideo,
              active: item.saved,
              activeColor: accent,
              onTap: onSave,
              onLongPress: onSaveLongPress,
            ),
            if (!kidMode)
              _ActionButton(
                key: const Key('action-earmark'),
                icon: item.earmarked
                    ? Icons.card_giftcard
                    : Icons.card_giftcard_outlined,
                label: l10n.actionEarmarkShort,
                tooltip: l10n.earmarkTitle,
                active: item.earmarked,
                activeColor: accent,
                onTap: onEarmark,
              ),
            if (!kidMode)
              _ActionButton(
                key: const Key('action-comments'),
                icon: Icons.chat_bubble_outline,
                // Zahl statt Wort: passt auch auf schmale Geräte
                label: '${item.commentCount}',
                tooltip: l10n.actionComments,
                onTap: onComments,
              ),
            _ActionButton(
              key: const Key('action-share'),
              icon: Icons.ios_share,
              label: l10n.actionShare,
              tooltip: l10n.actionShare,
              onTap: onShare,
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onTap,
    this.onLongPress,
    this.active = false,
    this.activeColor,
    super.key,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool active;
  final Color? activeColor;

  @override
  Widget build(BuildContext context) {
    final color = active ? activeColor : Colors.white;
    return Expanded(
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          onLongPress: onLongPress,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: color, size: 24),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: color),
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
