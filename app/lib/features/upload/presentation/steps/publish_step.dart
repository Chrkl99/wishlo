import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/app_failure_message.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/wishlo_theme.dart';
import '../../../profile/presentation/widgets/labels.dart';
import '../../../../core/format/money.dart';
import '../../domain/my_video.dart';
import '../../domain/shop_link.dart';
import '../upload_controller.dart';
import '../upload_labels.dart';

/// Schritt 5: Zusammenfassung, Hochladen mit Fortschritt, Ergebnis.
class PublishStep extends ConsumerWidget {
  const PublishStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = ref.watch(uploadControllerProvider);
    final controller = ref.read(uploadControllerProvider.notifier);
    final draft = state.draft;
    final sponsored = draft.kind == VideoKind.sponsored;

    if (state.phase == PublishPhase.done) {
      final status = state.result ?? VideoStatus.processing;
      return EmptyResult(
        icon: status == VideoStatus.live
            ? Icons.celebration_outlined
            : Icons.hourglass_top,
        message: switch (status) {
          VideoStatus.live => l10n.uploadResultLive,
          VideoStatus.review => l10n.uploadResultReview,
          _ => l10n.uploadResultProcessing,
        },
        actions: [
          FilledButton(
            key: const Key('upload-to-my-videos'),
            onPressed: () {
              controller.reset();
              context.go(AppRoutes.myVideos);
            },
            child: Text(l10n.uploadToMyVideos),
          ),
          TextButton(
            key: const Key('upload-another'),
            onPressed: controller.reset,
            child: Text(l10n.uploadAnother),
          ),
        ],
      );
    }

    final uploading = state.phase == PublishPhase.uploading;
    final error = state.phase == PublishPhase.failed && state.error != null
        ? AppFailure.from(state.error!).message(l10n)
        : null;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(l10n.uploadSummaryTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.movie_outlined),
                title: Text(
                  l10n.uploadClipLength(formatClock(draft.clipLength)),
                ),
                subtitle: draft.overlayText.trim().isEmpty
                    ? null
                    : Text(draft.overlayText.trim()),
              ),
              ListTile(
                leading: const Icon(Icons.sell_outlined),
                title: Text(
                  sponsored
                      ? l10n.uploadSummarySponsored(draft.brand.trim())
                      : l10n.uploadKindWishlo,
                ),
                subtitle: Text(
                  [
                    if (draft.categorySlug != null)
                      categoryLabel(l10n, draft.categorySlug!),
                    ...draft.tags.map((t) => '#$t'),
                  ].join(' · '),
                ),
              ),
              for (final (i, link) in draft.cleanLinks.indexed)
                ListTile(
                  key: Key('summary-link-$i'),
                  dense: true,
                  leading: const Icon(Icons.link),
                  title: Text(
                    _linkTitle(draft.checkFor(link), link),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(_linkSubtitle(context, draft.checkFor(link))),
                ),
              if (sponsored && draft.discountCode.trim().isNotEmpty)
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.local_offer_outlined),
                  title: Text(
                    l10n.uploadSummaryCode(draft.discountCode.trim()),
                  ),
                ),
              if (sponsored)
                ListTile(
                  leading: Icon(
                    Icons.campaign_outlined,
                    color: WishloTheme.of(context).adLabel,
                  ),
                  title: Text(l10n.feedAdLabel),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(l10n.uploadSummaryHint, style: theme.textTheme.bodySmall),
        const SizedBox(height: 24),
        if (uploading) ...[
          LinearProgressIndicator(
            key: const Key('upload-progress'),
            value: state.progress,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.uploadUploading((state.progress * 100).round()),
            textAlign: TextAlign.center,
          ),
        ] else ...[
          if (error != null) ...[
            Text(
              error,
              key: const Key('upload-error'),
              style: TextStyle(color: theme.colorScheme.error),
            ),
            const SizedBox(height: 12),
          ],
          FilledButton.icon(
            key: const Key('upload-publish'),
            onPressed: draft.isComplete ? controller.publish : null,
            icon: const Icon(Icons.cloud_upload_outlined),
            label: Text(error == null ? l10n.uploadPublish : l10n.uploadRetry),
          ),
        ],
      ],
    );
  }
}

String _linkTitle(ShopLinkCheck? c, String link) =>
    c?.title ?? c?.merchant ?? link;

String _linkSubtitle(BuildContext context, ShopLinkCheck? c) {
  if (c == null) return '';
  final price = c.priceCents;
  return price == null
      ? c.merchant
      : '${c.merchant} · ${formatCentsIn(context, price, currency: c.currency ?? 'EUR')}';
}

class EmptyResult extends StatelessWidget {
  const EmptyResult({
    required this.icon,
    required this.message,
    required this.actions,
    super.key,
  });

  final IconData icon;
  final String message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(icon, size: 56, color: theme.colorScheme.secondary),
            const SizedBox(height: 16),
            Text(
              message,
              key: const Key('upload-result'),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 24),
            ...actions,
          ],
        ),
      ),
    );
  }
}
