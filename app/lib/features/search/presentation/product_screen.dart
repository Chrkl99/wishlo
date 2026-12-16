import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/app_failure_message.dart';
import '../../../core/format/money.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/snack.dart';
import '../../chat/presentation/chat_video_screen.dart';
import '../../feed/presentation/sheets/earmark_sheet.dart';
import '../../prices/presentation/offers_sheet.dart';
import '../../profile/presentation/my_profiles_controller.dart';
import '../domain/search_models.dart';
import 'search_controller.dart';
import 'widgets/search_widgets.dart';

/// Ein Geschenk: Preis, Wunsch, "Hab ich" mit Bewertung, "Für wen?",
/// Zufriedenheit der Besitzer und Videos dazu. Gilt für das aktive Profil.
class ProductScreen extends ConsumerWidget {
  const ProductScreen({required this.productId, super.key});

  final String productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(activeProfileProvider);
    if (profile == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final provider = productPageControllerProvider(productId, profile.id);
    final page = ref.watch(provider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.productTitle)),
      body: switch (page) {
        AsyncData(:final value) => _ProductBody(
          page: value,
          kid: profile.isChild,
          kidName: profile.name,
          controller: ref.read(provider.notifier),
        ),
        AsyncError(:final error) => EmptyState(
          icon: Icons.card_giftcard,
          message: AppFailure.from(error).message(l10n),
          action: FilledButton.tonal(
            onPressed: () => ref.invalidate(provider),
            child: Text(l10n.actionRetry),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _ProductBody extends ConsumerWidget {
  const _ProductBody({
    required this.page,
    required this.kid,
    required this.kidName,
    required this.controller,
  });

  final ProductPage page;
  final bool kid;
  final String kidName;
  final ProductPageController controller;

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action, {
    String? success,
  }) async {
    try {
      await action();
      if (success != null && context.mounted) showSnack(context, success);
    } catch (e) {
      if (context.mounted) showFailure(context, e);
    }
  }

  Future<void> _toggleOwned(BuildContext context) async {
    if (page.owned) return _run(context, () => controller.setOwned(false));
    final l10n = AppLocalizations.of(context);
    try {
      await controller.setOwned(true);
    } catch (e) {
      if (context.mounted) showFailure(context, e);
      return;
    }
    if (!context.mounted) return;
    await _rate(context, l10n);
  }

  Future<void> _rate(BuildContext context, AppLocalizations l10n) async {
    final feedback = await askOwnedFeedback(
      context,
      current: page.mySatisfaction,
      comment: page.myComment,
    );
    if (feedback == null || !context.mounted) return;
    await _run(
      context,
      () => controller.rate(feedback.rating, comment: feedback.comment),
      success: feedback.isNegative
          ? l10n.ownedNegativeSnack
          : l10n.satisfactionThanks,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final s = page.satisfaction;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: ProductThumb(
            imageUrl: page.imageUrl,
            categorySlug: page.categorySlug,
            size: 180,
            radius: 24,
          ),
        ),
        const SizedBox(height: 16),
        Text(page.title, style: theme.textTheme.headlineSmall),
        if (page.brand != null)
          Text(page.brand!, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (page.priceFromCents != null)
              Text(
                l10n.feedPriceFrom(
                  formatCentsIn(
                    context,
                    page.priceFromCents!,
                    currency: page.currency,
                  ),
                ),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            TextButton.icon(
              key: const Key('product-compare'),
              icon: const Icon(Icons.storefront_outlined),
              // Direkt zum günstigsten Shop, danach Hinweis mit "Andere Shops"
              onPressed: () => OffersSheet.openCheapest(
                context,
                productId: page.id,
                productTitle: page.title,
              ),
              label: Text(
                page.priceFromCents == null
                    ? l10n.feedPriceUnknown
                    : l10n.feedWhereCheapest,
              ),
            ),
          ],
        ),
        if (s != null) ...[
          const SizedBox(height: 4),
          Row(
            key: const Key('product-satisfaction'),
            children: [
              StarRating(value: s.average),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  l10n.productStars(
                    s.average.toStringAsFixed(1).replaceAll('.', ','),
                    s.total,
                  ),
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilterChip(
              key: const Key('product-wish'),
              avatar: Icon(page.liked ? Icons.favorite : Icons.favorite_border),
              showCheckmark: false,
              selected: page.liked,
              label: Text(
                page.liked
                    ? l10n.productWished
                    : kid
                    ? l10n.productWishFor(kidName)
                    : l10n.productWish,
              ),
              onSelected: (on) => _run(context, () => controller.setLiked(on)),
            ),
            FilterChip(
              key: const Key('product-owned'),
              avatar: Icon(
                page.owned ? Icons.inventory_2 : Icons.inventory_2_outlined,
              ),
              showCheckmark: false,
              selected: page.owned,
              label: Text(l10n.productOwned),
              onSelected: (_) => _toggleOwned(context),
            ),
            // Vormerken ist eine Sache des Hauptprofils
            if (!kid)
              FilterChip(
                key: const Key('product-earmark'),
                avatar: const Icon(Icons.card_giftcard),
                showCheckmark: false,
                selected: page.earmarked,
                label: Text(l10n.productForWhom),
                onSelected: (_) async {
                  final result = await showEarmarkSheet(
                    context,
                    productId: page.id,
                    productTitle: page.title,
                    priceCents: page.priceFromCents,
                  );
                  if (result != null) controller.setEarmarked(result);
                },
              ),
          ],
        ),
        if (page.owned) ...[
          const SizedBox(height: 8),
          ListTile(
            key: const Key('product-my-rating'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.productMyRating),
            subtitle: page.mySatisfaction == null && page.myComment == null
                ? null
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (page.mySatisfaction != null)
                        StarRating(
                          value: page.mySatisfaction!.stars.toDouble(),
                        ),
                      if (page.myComment != null) Text('„${page.myComment}“'),
                    ],
                  ),
            trailing: TextButton(
              onPressed: () => _rate(context, l10n),
              child: Text(l10n.productRateNow),
            ),
          ),
        ],
        const SizedBox(height: 24),
        Text(
          l10n.productReviews,
          key: const Key('product-reviews'),
          style: theme.textTheme.titleMedium,
        ),
        if (s != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: _ReviewSummary(summary: s),
          ),
        if (page.reviews.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              l10n.productNoReviews,
              style: theme.textTheme.bodyMedium,
            ),
          )
        else
          for (final r in page.reviews) ProductReviewTile(review: r),
        const SizedBox(height: 24),
        Text(l10n.productVideos, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        if (page.videos.isEmpty)
          Text(l10n.productNoVideos, style: theme.textTheme.bodyMedium)
        else
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 9 / 14,
            children: [
              for (final v in page.videos)
                InkWell(
                  key: Key('product-video-${v.videoId}'),
                  borderRadius: BorderRadius.circular(12),
                  onTap: () =>
                      ChatVideoScreen.openPlayback(context, ref, v.playbackId),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: v.thumbnailUrl == null
                            ? ProductThumb(
                                categorySlug: page.categorySlug,
                                size: 200,
                                radius: 12,
                              )
                            : Image.network(
                                v.thumbnailUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => ProductThumb(
                                  categorySlug: page.categorySlug,
                                  size: 200,
                                  radius: 12,
                                ),
                              ),
                      ),
                      const Center(
                        child: Icon(
                          Icons.play_circle_outline,
                          color: Colors.white,
                          size: 36,
                        ),
                      ),
                      if (v.caption != null)
                        Positioned(
                          left: 6,
                          right: 6,
                          bottom: 6,
                          child: Text(
                            v.caption!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              shadows: [Shadow(blurRadius: 4)],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

/// Balken: wie viele Besitzer 5, 4, 3, 2 oder 1 Stern gegeben haben.
class _ReviewSummary extends StatelessWidget {
  const _ReviewSummary({required this.summary});

  final SatisfactionSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = summary.total == 0 ? 1 : summary.total;
    Widget row(int stars) => Padding(
      key: Key('stars-row-$stars'),
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text('$stars', style: theme.textTheme.bodySmall),
          ),
          const Icon(Icons.star_rounded, size: 14, color: Color(0xFFF5A623)),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: summary.count(stars) / total,
                minHeight: 8,
                color: theme.colorScheme.onSurface,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
              ),
            ),
          ),
          SizedBox(
            width: 32,
            child: Text(
              '${summary.count(stars)}',
              textAlign: TextAlign.end,
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
    return Column(children: [for (var i = 5; i >= 1; i--) row(i)]);
  }
}
