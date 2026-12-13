import 'package:material_ui/material_ui.dart';

import '../../../../core/format/money.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../domain/feed_item.dart';
import 'category_visual.dart';

/// Schmale Produktzeile unten im Video: Bild, Titel, "ab Preis" und
/// rechts "＋ Wunsch". Antippen öffnet die Produktseite (Bewertungen,
/// "Wo am günstigsten?").
class ProductCard extends StatelessWidget {
  const ProductCard({
    required this.item,
    required this.onOpen,
    this.onWish,
    this.forName,
    super.key,
  });

  final FeedItem item;
  final VoidCallback onOpen;

  /// "Wünsch ich mir"; null blendet den Knopf aus.
  final VoidCallback? onWish;

  /// Profil ohne App: "Für Oma" statt "Wunsch".
  final String? forName;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final price = item.priceFromCents;
    final priceText = price == null
        ? l10n.feedPriceUnknown
        : l10n.feedPriceFrom(
            formatCentsIn(context, price, currency: item.currency),
          );
    return Material(
      key: Key('product-card-${item.videoId}'),
      color: scheme.surface.withValues(alpha: 0.9),
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('product-open-${item.videoId}'),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: SizedBox.square(
                  dimension: 36,
                  child: item.productImageUrl != null
                      ? Image.network(
                          item.productImageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              CategoryTile(slug: item.categorySlug),
                        )
                      : CategoryTile(slug: item.categorySlug),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.productTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    Text(' · ', style: theme.textTheme.bodyMedium),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 96),
                      child: Text(
                        priceText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, size: 20, color: scheme.outline),
              if (onWish != null) ...[
                const SizedBox(width: 4),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 124),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _WishPill(
                      wished: item.wished,
                      label: item.wished
                          ? l10n.feedWishDone
                          : forName != null
                          ? l10n.feedWishFor(forName!)
                          : l10n.feedWishAdd,
                      onTap: onWish!,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _WishPill extends StatelessWidget {
  const _WishPill({
    required this.wished,
    required this.label,
    required this.onTap,
  });

  final bool wished;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      minimumSize: const Size(0, 34),
      visualDensity: VisualDensity.compact,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
    final icon = Icon(wished ? Icons.check : Icons.add, size: 18);
    return wished
        ? FilledButton.tonalIcon(
            key: const Key('action-wish'),
            style: style,
            onPressed: onTap,
            icon: icon,
            label: Text(label),
          )
        : FilledButton.icon(
            key: const Key('action-wish'),
            style: style,
            onPressed: onTap,
            icon: icon,
            label: Text(label),
          );
  }
}
