import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/app_failure_message.dart';
import '../../../core/format/money.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/widgets/snack.dart';
import '../data/prices_repository.dart';
import '../domain/offer.dart';
import 'prices_controller.dart';

/// "Wo am günstigsten?": Angebote nach Gesamtpreis inkl. Versand, mit Stand
/// der Preise und Affiliate-Hinweis. Aufrufbar aus Feed und Wunschliste.
class OffersSheet extends ConsumerWidget {
  const OffersSheet({
    required this.productId,
    required this.productTitle,
    super.key,
  });

  final String productId;
  final String productTitle;

  static Future<void> show(
    BuildContext context, {
    required String productId,
    required String productTitle,
  }) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) =>
        OffersSheet(productId: productId, productTitle: productTitle),
  );

  /// "Wo am günstigsten?" → direkt zum günstigsten Shop (In-App-Browser).
  /// Danach kurz der Shop mit Preis und "Andere Shops" für die ganze Liste.
  /// Ohne Angebote oder bei Fehlern: die Liste.
  static Future<void> openCheapest(
    BuildContext context, {
    required String productId,
    required String productTitle,
  }) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    Future<void> list() =>
        show(context, productId: productId, productTitle: productTitle);
    try {
      final offers = await container.read(
        productOffersProvider(productId).future,
      );
      if (!context.mounted) return;
      if (offers.offers.isEmpty) return await list();
      final best = offers.offers.first;
      final price = formatCentsIn(
        context,
        best.totalCents,
        currency: best.currency,
      );
      final url = await container
          .read(pricesRepositoryProvider)
          .openLink(best.id);
      final ok = await container.read(linkOpenerProvider)(Uri.parse(url));
      if (!context.mounted) return;
      if (!ok) {
        showSnack(context, l10n.offersOpenFailed);
        return await list();
      }
      messenger.showSnackBar(
        SnackBar(
          key: const Key('offers-redirect'),
          content: Text(l10n.offersRedirect(best.merchant, price)),
          action: SnackBarAction(
            label: l10n.offersOtherShops,
            onPressed: () {
              if (context.mounted) list();
            },
          ),
        ),
      );
    } catch (_) {
      if (context.mounted) await list();
    }
  }

  Future<void> _open(BuildContext context, WidgetRef ref, Offer offer) async {
    final l10n = AppLocalizations.of(context);
    try {
      final url = await ref.read(pricesRepositoryProvider).openLink(offer.id);
      final ok = await ref.read(linkOpenerProvider)(Uri.parse(url));
      if (!ok && context.mounted) showSnack(context, l10n.offersOpenFailed);
    } on AppFailure catch (e) {
      if (!context.mounted) return;
      if (e is NotFoundFailure) {
        // Angebote wurden zwischendurch ersetzt
        ref.invalidate(productOffersProvider(productId));
        showSnack(context, l10n.offersChanged);
      } else {
        showSnack(context, e.message(l10n));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final offers = ref.watch(productOffersProvider(productId));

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
              child: Text(l10n.offersTitle, style: theme.textTheme.titleLarge),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(productTitle, style: theme.textTheme.bodyMedium),
            ),
            Flexible(
              child: offers.when(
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
                        key: const Key('offers-retry'),
                        onPressed: () =>
                            ref.invalidate(productOffersProvider(productId)),
                        child: Text(l10n.actionRetry),
                      ),
                    ],
                  ),
                ),
                data: (list) => _OfferListView(
                  list: list,
                  onOpen: (o) => _open(context, ref, o),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _AdBadge(label: l10n.offersAdLabel),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.offersAffiliateHint,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OfferListView extends StatelessWidget {
  const _OfferListView({required this.list, required this.onOpen});

  final OfferList list;
  final ValueChanged<Offer> onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final notes = <Widget>[
      if (list.showsLastKnown && list.offers.isNotEmpty)
        _Note(
          key: const Key('offers-last-known'),
          icon: Icons.history,
          text: list.status == OffersStatus.busy
              ? l10n.offersUpdating
              : l10n.offersLastKnown,
        )
      else if (list.isStale)
        _Note(
          key: const Key('offers-stale'),
          icon: Icons.schedule,
          text: l10n.offersStale,
        ),
    ];

    if (list.offers.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          list.status == OffersStatus.busy
              ? l10n.offersUpdating
              : list.showsLastKnown
              ? l10n.offersUnavailable
              : l10n.offersEmpty,
          key: const Key('offers-empty'),
        ),
      );
    }

    final fetchedAt = list.fetchedAt!;
    return ListView(
      shrinkWrap: true,
      children: [
        ...notes,
        for (final (i, o) in list.offers.indexed) ...[
          if (i > 0) const Divider(height: 1),
          _OfferTile(offer: o, cheapest: i == 0, onTap: () => onOpen(o)),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
          child: Text(
            _updatedLabel(l10n, fetchedAt, DateTime.now()),
            key: const Key('offers-updated'),
            style: theme.textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}

/// "Gerade aktualisiert" / "Stand: vor 3 Std." / "Stand: 12.12.2026".
String _updatedLabel(AppLocalizations l10n, DateTime at, DateTime now) {
  final diff = now.difference(at);
  if (diff.inMinutes < 5) return l10n.offersUpdatedJustNow;
  if (diff.inHours < 1) return l10n.offersUpdatedMinutes(diff.inMinutes);
  if (diff.inHours < 24) return l10n.offersUpdatedHours(diff.inHours);
  return l10n.offersUpdatedDate(at.toLocal());
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text, super.key});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.onSecondaryContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSecondaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdBadge extends StatelessWidget {
  const _AdBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outline),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(label, style: theme.textTheme.labelSmall),
    );
  }
}

class _OfferTile extends StatelessWidget {
  const _OfferTile({
    required this.offer,
    required this.cheapest,
    required this.onTap,
  });

  final Offer offer;
  final bool cheapest;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final shipping = offer.shippingCents == 0
        ? l10n.offersFreeShipping
        : l10n.offersShipping(
            formatCentsIn(
              context,
              offer.shippingCents,
              currency: offer.currency,
            ),
          );
    return ListTile(
      key: Key('offer-${offer.id}'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      title: Text(offer.merchant),
      subtitle: Text(
        [
          formatCentsIn(context, offer.priceCents, currency: offer.currency),
          shipping,
          ?offer.deliveryTime,
        ].join(' · '),
      ),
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
      onTap: onTap,
    );
  }
}
