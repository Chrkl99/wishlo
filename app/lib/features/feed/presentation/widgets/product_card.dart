import 'package:material_ui/material_ui.dart';

import '../../../../core/format/money.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../../core/theme/wishlo_theme.dart';
import '../../../prices/domain/price_stand.dart';
import '../../../upload/domain/shop_link.dart';
import '../../domain/feed_item.dart';
import 'category_visual.dart';

/// Overlay unten im Video. Preis und Knöpfe sind immer Teil der App, nie ins
/// Video eingebrannt.
///
/// Wishlo-Video: „ab XX € bei Shop“, Stand, „Zum Shop“, „Weitere Shops“,
/// Hinweis „Anzeige · Provisionslink“. Kein „am günstigsten“.
/// Gesponsertes Video: „Werbung“, Marke, Rabattcode mit „Kopieren“ und
/// „Zum Shop“ mit dem Link des Creators. Kein Preisvergleich.
/// Beide: „Ich hab's gekauft“.
class ProductCard extends StatelessWidget {
  const ProductCard({
    required this.item,
    required this.onToShop,
    required this.onMoreShops,
    required this.onCopyCode,
    required this.onBought,
    super.key,
  });

  final FeedItem item;
  final VoidCallback onToShop;
  final VoidCallback onMoreShops;
  final VoidCallback onCopyCode;
  final VoidCallback onBought;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sponsored = item.kind == VideoKind.sponsored;
    return Material(
      key: Key('product-card-${item.videoId}'),
      color: theme.colorScheme.surface.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: sponsored
              ? _sponsored(context, theme)
              : _wishlo(context, theme),
        ),
      ),
    );
  }

  List<Widget> _wishlo(BuildContext context, ThemeData theme) {
    final l10n = AppLocalizations.of(context);
    final price = item.priceFromCents;
    final merchant = item.priceMerchant;
    return [
      Row(
        children: [
          _Thumb(item: item),
          const SizedBox(width: 12),
          Expanded(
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
                      : merchant == null
                      ? l10n.feedPriceFrom(_money(context, price))
                      : l10n.feedPriceFromAt(_money(context, price), merchant),
                  key: Key('price-line-${item.videoId}'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                // Stand des Preises: nur bei aktuellem Preis
                if (price != null)
                  Text(
                    '${_stand(context)} · ${l10n.priceShippingExtra}',
                    key: Key('price-stand-${item.videoId}'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall,
                  ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            child: _ShopButton(
              key: Key('to-shop-${item.videoId}'),
              label: l10n.feedToShop,
              onPressed: onToShop,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton(
              key: Key('more-shops-${item.videoId}'),
              style: _compact,
              onPressed: onMoreShops,
              child: Text(l10n.feedMoreShops, maxLines: 1),
            ),
          ),
        ],
      ),
      _Footer(
        item: item,
        note: Text(
          l10n.feedAffiliateNote,
          key: Key('affiliate-note-${item.videoId}'),
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        onBought: onBought,
      ),
    ];
  }

  List<Widget> _sponsored(BuildContext context, ThemeData theme) {
    final l10n = AppLocalizations.of(context);
    final code = item.discountCode;
    final brand = item.brand ?? item.productTitle;
    return [
      Row(
        children: [
          _Thumb(item: item),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _AdTag(
                      key: Key('sponsored-label-${item.videoId}'),
                      text: l10n.feedAdLabel,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        brand,
                        key: Key('brand-${item.videoId}'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                if (item.brand != null && item.productTitle != item.brand)
                  Text(
                    item.productTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
              ],
            ),
          ),
        ],
      ),
      if (code != null && code.isNotEmpty) ...[
        const SizedBox(height: 8),
        _DiscountCode(videoId: item.videoId, code: code, onCopy: onCopyCode),
      ],
      const SizedBox(height: 8),
      _ShopButton(
        key: Key('to-shop-${item.videoId}'),
        label: l10n.feedToShop,
        onPressed: onToShop,
      ),
      _Footer(item: item, onBought: onBought),
    ];
  }

  String _money(BuildContext context, int cents) =>
      formatCentsIn(context, cents, currency: item.currency);

  /// „Stand: heute“ oder „Stand: 14.12.2026“.
  String _stand(BuildContext context) => priceStandLabel(
    AppLocalizations.of(context),
    item.priceIsToday,
    item.priceFetchedAt,
    short: true,
  );
}

final _compact = ButtonStyle(
  padding: const WidgetStatePropertyAll(
    EdgeInsets.symmetric(horizontal: 12, vertical: 8),
  ),
  visualDensity: VisualDensity.compact,
);

class _ShopButton extends StatelessWidget {
  const _ShopButton({required this.label, required this.onPressed, super.key});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    style: _compact,
    onPressed: onPressed,
    icon: const Icon(Icons.open_in_new, size: 18),
    label: Text(label, maxLines: 1),
  );
}

/// Untere Zeile: links ein kleiner Hinweis, rechts „Ich hab's gekauft“.
class _Footer extends StatelessWidget {
  const _Footer({required this.item, required this.onBought, this.note});

  final FeedItem item;
  final Widget? note;
  final VoidCallback onBought;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(child: note ?? const SizedBox.shrink()),
        TextButton.icon(
          key: Key('bought-${item.videoId}'),
          style: const ButtonStyle(
            visualDensity: VisualDensity.compact,
            padding: WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: 8),
            ),
          ),
          onPressed: item.owned ? null : onBought,
          icon: Icon(
            item.owned ? Icons.check_circle : Icons.shopping_bag_outlined,
            size: 18,
          ),
          label: Text(item.owned ? l10n.feedBoughtDone : l10n.feedBought),
        ),
      ],
    );
  }
}

class _DiscountCode extends StatelessWidget {
  const _DiscountCode({
    required this.videoId,
    required this.code,
    required this.onCopy,
  });

  final String videoId;
  final String code;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outline),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.feedDiscountCode, style: theme.textTheme.labelSmall),
                SelectableText(
                  code,
                  key: Key('discount-code-$videoId'),
                  maxLines: 1,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
          ),
          FilledButton.tonalIcon(
            key: Key('copy-code-$videoId'),
            style: _compact,
            onPressed: onCopy,
            icon: const Icon(Icons.copy, size: 18),
            label: Text(l10n.feedCopyCode),
          ),
        ],
      ),
    );
  }
}

class _AdTag extends StatelessWidget {
  const _AdTag({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: WishloTheme.of(context).adLabel,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelSmall
          ?.copyWith(color: Colors.black, fontWeight: FontWeight.w700),
    ),
  );
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.item});

  final FeedItem item;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: SizedBox.square(
      dimension: 48,
      child: item.productImageUrl != null
          ? Image.network(
              item.productImageUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => CategoryTile(slug: item.categorySlug),
            )
          : CategoryTile(slug: item.categorySlug),
    ),
  );
}
