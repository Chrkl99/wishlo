import 'package:material_ui/material_ui.dart';

import '../../../../core/format/money.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../feed/presentation/widgets/category_visual.dart';
import '../../domain/wish.dart';
import 'wish_source.dart';

/// Produktbild oder Kategorie-Platzhalter.
class ProductImage extends StatelessWidget {
  const ProductImage({
    required this.url,
    required this.categorySlug,
    super.key,
  });

  final String? url;
  final String? categorySlug;

  @override
  Widget build(BuildContext context) {
    final fallback = CategoryTile(slug: categorySlug, iconSize: 36);
    final u = url;
    if (u == null) return fallback;
    return Image.network(
      u,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

String wishStatusLabel(AppLocalizations l10n, Wish wish) =>
    switch (wish.status) {
      WishStatus.free => l10n.wishStatusFree,
      WishStatus.reservedByMe => l10n.wishStatusMine,
      WishStatus.group => l10n.wishStatusGroup,
      WishStatus.reserved when wish.reservedByName != null =>
        l10n.wishStatusReservedBy(wish.reservedByName!),
      _ => l10n.wishStatusReserved,
    };

/// Wunsch im Raster: Bild, Titel, "Preis ab", Markierungen.
class WishCard extends StatelessWidget {
  const WishCard({
    required this.wish,
    required this.onTap,
    this.sourceOwner,
    this.onSourceTap,
    super.key,
  });

  final Wish wish;
  final VoidCallback onTap;

  /// Liste eines Profils ohne App: Name der Person; zeigt, woher der
  /// Wunsch stammt (oder fragt danach).
  final String? sourceOwner;
  final VoidCallback? onSourceTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final status = wish.status;
    return Card(
      key: Key('wish-${wish.itemId}'),
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Opacity(
                    opacity: wish.hidden ? 0.4 : 1,
                    child: wish.isCustom
                        ? ColoredBox(
                            color: scheme.secondaryContainer,
                            child: Icon(
                              Icons.edit_note,
                              size: 48,
                              color: scheme.onSecondaryContainer,
                            ),
                          )
                        : ProductImage(
                            url: wish.imageUrl,
                            categorySlug: wish.categorySlug,
                          ),
                  ),
                  if (wish.isCustom && !wish.hidden)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: _Badge(
                        icon: Icons.edit_outlined,
                        text: l10n.wishCustomBadge,
                        background: scheme.surface,
                        foreground: scheme.onSurface,
                      ),
                    ),
                  if (wish.isTopWish)
                    Positioned(
                      top: 6,
                      left: 6,
                      child: _Badge(
                        icon: Icons.favorite,
                        text: l10n.wishTopLabel,
                        background: scheme.secondary,
                        foreground: scheme.onSecondary,
                      ),
                    ),
                  if (wish.hidden)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: _Badge(
                        icon: Icons.visibility_off_outlined,
                        text: l10n.wishHiddenBadge,
                        background: scheme.surface,
                        foreground: scheme.onSurface,
                      ),
                    ),
                  if (status != null && status != WishStatus.free)
                    Positioned(
                      left: 6,
                      right: 6,
                      bottom: 6,
                      child: _Badge(
                        key: Key('wish-status-${wish.itemId}'),
                        icon: status == WishStatus.group
                            ? Icons.groups
                            : Icons.redeem,
                        text: wishStatusLabel(l10n, wish),
                        background: switch (status) {
                          WishStatus.reservedByMe => scheme.primary,
                          WishStatus.group => scheme.tertiary,
                          _ => scheme.inverseSurface,
                        },
                        foreground: switch (status) {
                          WishStatus.reservedByMe => scheme.onPrimary,
                          WishStatus.group => scheme.onTertiary,
                          _ => scheme.onInverseSurface,
                        },
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    wish.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    wish.priceFromCents == null
                        ? (wish.isCustom
                              ? (wish.note ?? '')
                              : (wish.brand ?? ''))
                        : l10n.feedPriceFrom(
                            formatCentsIn(
                              context,
                              wish.priceFromCents!,
                              currency: wish.currency,
                            ),
                          ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                  if (sourceOwner != null) _sourceLine(context, l10n),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

extension on WishCard {
  Widget _sourceLine(BuildContext context, AppLocalizations l10n) {
    final scheme = Theme.of(context).colorScheme;
    final text = wishSourceText(l10n, wish, sourceOwner!);
    final missing = wish.source == null;
    final color = missing ? scheme.primary : scheme.onSurfaceVariant;
    return InkWell(
      key: Key('wish-source-line-${wish.itemId}'),
      onTap: onSourceTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            Icon(
              missing ? Icons.help_outline : Icons.chat_bubble_outline,
              size: 13,
              color: color,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                missing && wish.addedByMe
                    ? l10n.wishSourceMissing
                    : (text ?? l10n.wishSourceMissing),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.icon,
    required this.text,
    required this.background,
    required this.foreground,
    super.key,
  });

  final IconData icon;
  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: foreground),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    ),
  );
}
