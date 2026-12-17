import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/app_failure_message.dart';
import '../../../core/format/money.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../domain/price_stand.dart';
import '../domain/video_price.dart';
import 'prices_controller.dart';

/// "Weitere Shops": alle Shop-Links eines Wishlo-Videos mit aktuellem Preis.
/// Sortiert nach Preis, aber ohne "am günstigsten"-Hinweis. Links ohne
/// aktuellen Preis stehen am Ende mit "Preis im Shop".
class ShopLinksSheet extends ConsumerWidget {
  const ShopLinksSheet({
    required this.videoId,
    required this.productTitle,
    required this.onOpen,
    super.key,
  });

  final String videoId;
  final String productTitle;

  /// Öffnet den gewählten Link (Klick zählen, In-App-Browser).
  final ValueChanged<VideoPrice> onOpen;

  static Future<void> show(
    BuildContext context, {
    required String videoId,
    required String productTitle,
    required ValueChanged<VideoPrice> onOpen,
  }) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => ShopLinksSheet(
      videoId: videoId,
      productTitle: productTitle,
      onOpen: onOpen,
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final prices = ref.watch(videoPricesProvider(videoId));

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
              child: Text(l10n.shopsTitle, style: theme.textTheme.titleLarge),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(productTitle, style: theme.textTheme.bodyMedium),
            ),
            Flexible(
              child: prices.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(AppFailure.from(e).message(l10n)),
                      const SizedBox(height: 8),
                      TextButton(
                        key: const Key('shops-retry'),
                        onPressed: () =>
                            ref.invalidate(videoPricesProvider(videoId)),
                        child: Text(l10n.actionRetry),
                      ),
                    ],
                  ),
                ),
                data: (list) => list.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          l10n.shopsEmpty,
                          key: const Key('shops-empty'),
                        ),
                      )
                    : ListView(
                        shrinkWrap: true,
                        children: [
                          for (final (i, p) in list.indexed) ...[
                            if (i > 0) const Divider(height: 1),
                            _ShopTile(price: p, onTap: () => onOpen(p)),
                          ],
                        ],
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: Text(
                '${l10n.feedAffiliateNote}\n${l10n.shopsAffiliateHint}',
                key: const Key('shops-affiliate-hint'),
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShopTile extends StatelessWidget {
  const _ShopTile({required this.price, required this.onTap});

  final VideoPrice price;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cents = price.priceCents;
    final subtitle = !price.available
        ? l10n.shopsUnavailable
        : cents == null
        ? null
        : '${priceStandLabel(l10n, price.isToday, price.fetchedAt, short: true)}'
              ' · ${l10n.priceShippingExtra}';
    return ListTile(
      key: Key('shop-${price.linkId}'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      title: Text(price.merchant),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            cents == null
                ? l10n.feedPriceUnknown
                : formatCentsIn(context, cents, currency: price.currency),
            style: cents == null
                ? theme.textTheme.bodyMedium
                : theme.textTheme.titleMedium,
          ),
          const SizedBox(width: 8),
          const Icon(Icons.open_in_new, size: 18),
        ],
      ),
      onTap: onTap,
    );
  }
}
