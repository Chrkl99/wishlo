import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../../../core/format/money.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../upload/domain/shop_link.dart';
import '../../domain/feed_item.dart';
import 'category_visual.dart';

/// Schmale Produktzeile unten im Video: Bild, Titel, "ab Preis".
/// Antippen öffnet die Produktseite (Bewertungen,
/// "Wo am günstigsten?").
///
/// Gesponserte Videos (Kooperation des Creators) haben keinen
/// Preisvergleich: Die Zeile zeigt Marke und Rabattcode und öffnet
/// direkt den unveränderten Link des Creators.
class ProductCard extends StatelessWidget {
  const ProductCard({
    required this.item,
    required this.onOpen,
    this.onCopyCode,
    super.key,
  });

  final FeedItem item;
  final VoidCallback onOpen;
  final VoidCallback? onCopyCode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Milchglas auf dem Video: helle Schrift, feine Kante
    final base = Theme.of(context);
    final theme = base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: Colors.white,
        displayColor: Colors.white,
      ),
      colorScheme: base.colorScheme.copyWith(
        primary: Colors.white,
        outline: Colors.white70,
      ),
      iconTheme: const IconThemeData(color: Colors.white),
    );
    final scheme = theme.colorScheme;
    final sponsored = item.kind == VideoKind.sponsored;
    final code = item.discountCode;
    final price = item.priceFromCents;
    final title = sponsored
        ? (item.brand ?? item.productTitle)
        : item.productTitle;
    final priceText = sponsored
        ? (code != null && code.isNotEmpty
              ? l10n.feedCodeShort(code)
              : l10n.feedToShop)
        : price == null
        ? l10n.feedPriceUnknown
        : l10n.feedPriceFrom(
            formatCentsIn(context, price, currency: item.currency),
          );
    final radius = BorderRadius.circular(16);
    return Theme(
      data: theme,
      child: ClipRRect(
        key: Key('product-card-${item.videoId}'),
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Material(
            color: const Color(0x33FFFFFF),
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: const BorderSide(color: Color(0x33FFFFFF)),
            ),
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
                          if (sponsored) ...[
                            _AdTag(
                              key: Key('sponsored-label-${item.videoId}'),
                              text: l10n.feedAdLabel,
                            ),
                            const SizedBox(width: 6),
                          ],
                          Flexible(
                            flex: 2,
                            child: Text(
                              title,
                              key: Key('product-title-${item.videoId}'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Text(
                            ' · ',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.white54,
                            ),
                          ),
                          Flexible(
                            child: Text(
                              priceText,
                              key: Key('price-line-${item.videoId}'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (sponsored && code != null && code.isNotEmpty)
                      IconButton(
                        key: Key('copy-code-${item.videoId}'),
                        tooltip: l10n.feedCopyCode,
                        visualDensity: VisualDensity.compact,
                        onPressed: onCopyCode,
                        icon: const Icon(
                          Icons.copy_rounded,
                          size: 18,
                          color: Colors.white,
                        ),
                      )
                    else
                      Icon(
                        sponsored
                            ? Icons.north_east_rounded
                            : Icons.chevron_right_rounded,
                        size: 20,
                        color: scheme.outline,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AdTag extends StatelessWidget {
  const _AdTag({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outline),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(text, style: theme.textTheme.labelSmall),
    );
  }
}
