import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/format/money.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../../core/widgets/snack.dart';
import '../../domain/feed_item.dart';
import '../feed_controller.dart';

/// "Wo am günstigsten?": Angebote sortiert nach Gesamtpreis inkl. Versand.
/// Bis Meilenstein 6 kommen sie aus dem Zwischenspeicher (Seed-Daten).
class OffersSheet extends ConsumerWidget {
  const OffersSheet({required this.item, super.key});

  final FeedItem item;

  static Future<void> show(BuildContext context, FeedItem item) =>
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (_) => OffersSheet(item: item),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final offers = ref.watch(productOffersProvider(item.productId));

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
              child: Text(l10n.offersTitle, style: theme.textTheme.titleLarge),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(item.productTitle, style: theme.textTheme.bodyMedium),
            ),
            Flexible(
              child: offers.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, _) => Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(l10n.errorGeneric),
                ),
                data: (list) => list.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(l10n.offersEmpty),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: list.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, i) =>
                            _OfferTile(offer: list[i], cheapest: i == 0),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
              child: Text(
                l10n.offersAffiliateHint,
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OfferTile extends StatelessWidget {
  const _OfferTile({required this.offer, required this.cheapest});

  final Offer offer;
  final bool cheapest;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final shipping = offer.shippingCents == 0
        ? l10n.offersFreeShipping
        : l10n.offersShipping(formatCentsIn(context, offer.shippingCents));
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      title: Text(offer.merchant),
      subtitle: Text([shipping, ?offer.deliveryTime].join(' · ')),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            formatCentsIn(context, offer.totalCents, currency: offer.currency),
            style: theme.textTheme.titleMedium,
          ),
          if (cheapest)
            Text(
              l10n.offersCheapest,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
        ],
      ),
      onTap: () async {
        final ok = await launchUrl(
          Uri.parse(offer.url),
          mode: LaunchMode.externalApplication,
        ).catchError((_) => false);
        if (!ok && context.mounted) showSnack(context, l10n.offersOpenFailed);
      },
    );
  }
}
