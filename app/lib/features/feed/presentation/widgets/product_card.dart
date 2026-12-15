import 'package:material_ui/material_ui.dart';

import '../../../../core/format/money.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../prices/domain/price_stand.dart';
import '../../domain/feed_item.dart';
import 'category_visual.dart';

/// Karte unten im Video: Produkt, "Preis ab" mit Stand und "Preise vergleichen".
class ProductCard extends StatelessWidget {
  const ProductCard({required this.item, required this.onCompare, super.key});

  final FeedItem item;
  final VoidCallback onCompare;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final price = item.priceFromCents;
    return Material(
      key: Key('product-card-${item.videoId}'),
      color: theme.colorScheme.surface.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onCompare,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox.square(
                  dimension: 52,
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
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.productTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                    Text(
                      price == null
                          ? l10n.feedPriceUnknown
                          : l10n.feedPriceFrom(
                              formatCentsIn(
                                context,
                                price,
                                currency: item.currency,
                              ),
                            ),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    // Stand des Preises: nur bei aktuellem Preis
                    if (price != null)
                      Text(
                        '${priceStandLabel(l10n, item.priceIsToday, item.priceFetchedAt)}'
                        ' · ${l10n.priceShippingExtra}',
                        key: Key('price-stand-${item.videoId}'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 2,
                child: FilledButton.tonal(
                  key: Key('compare-${item.videoId}'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: onCompare,
                  child: Text(
                    l10n.feedComparePrices,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
