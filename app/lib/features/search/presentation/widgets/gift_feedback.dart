import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure_message.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../wishlist/presentation/wishlist_controller.dart';
import '../../data/search_repository.dart';
import '../../domain/search_models.dart';
import '../search_controller.dart';
import 'search_widgets.dart';

/// "Hat es gefallen?" beantworten: Sterne + optional ein Satz. Landet unter
/// "Hab ich schon" des Beschenkten und zählt anonym für andere.
Future<void> answerGiftFeedback(
  BuildContext context,
  WidgetRef ref,
  GiftFeedbackRequest r,
) async {
  final l10n = AppLocalizations.of(context);
  // Vor dem Warten sichern: das auslösende Widget kann danach weg sein
  final container = ProviderScope.containerOf(context, listen: false);
  final messenger = ScaffoldMessenger.of(context);
  final repo = container.read(searchRepositoryProvider);
  final answer = await askOwnedFeedback(
    context,
    title: r.isMe
        ? l10n.giftFeedbackTitleMe(r.productTitle)
        : l10n.giftFeedbackTitleFor(r.productTitle, r.recipientName),
    hint: l10n.giftFeedbackHint,
  );
  if (answer == null || answer.rating == null) return;
  try {
    await repo.answerFeedback(
      r.id,
      rating: answer.rating,
      comment: answer.comment,
    );
    container
      ..invalidate(giftFeedbackRequestsProvider)
      ..invalidate(ownedProductsProvider(r.recipientProfileId));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.giftFeedbackThanks)));
  } catch (e) {
    if (context.mounted) showFailure(context, e);
  }
}

/// Offene Rückfragen für ein Profil (eigenes oder Profil ohne App).
class GiftFeedbackCards extends ConsumerWidget {
  const GiftFeedbackCards({
    required this.profileId,
    this.alsoFor = const {},
    super.key,
  });

  final String profileId;

  /// Weitere Profile, z. B. die eigenen Kinder im eigenen Profil.
  final Set<String> alsoFor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final open = [
      for (final r
          in ref.watch(giftFeedbackRequestsProvider).value ??
              const <GiftFeedbackRequest>[])
        if (r.recipientProfileId == profileId ||
            alsoFor.contains(r.recipientProfileId))
          r,
    ];
    if (open.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        for (final r in open)
          Card(
            key: Key('gift-feedback-${r.id}'),
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 8, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      ProductThumb(imageUrl: r.productImageUrl, size: 44),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              r.isMe
                                  ? l10n.giftFeedbackTitleMe(r.productTitle)
                                  : l10n.giftFeedbackTitleFor(
                                      r.productTitle,
                                      r.recipientName,
                                    ),
                              style: theme.textTheme.titleSmall,
                            ),
                            if (r.giverName != null)
                              Text(
                                r.fromGroup
                                    ? l10n.giftFeedbackFromGroup(r.giverName!)
                                    : l10n.giftFeedbackFrom(r.giverName!),
                                style: theme.textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  OverflowBar(
                    alignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        key: Key('gift-feedback-skip-${r.id}'),
                        onPressed: () async {
                          try {
                            await ref
                                .read(searchRepositoryProvider)
                                .answerFeedback(r.id);
                            ref.invalidate(giftFeedbackRequestsProvider);
                          } catch (e) {
                            if (context.mounted) showFailure(context, e);
                          }
                        },
                        child: Text(
                          r.isMe
                              ? l10n.giftFeedbackNoRating
                              : l10n.giftFeedbackDontKnow,
                        ),
                      ),
                      FilledButton.tonal(
                        key: Key('gift-feedback-rate-${r.id}'),
                        onPressed: () => answerGiftFeedback(context, ref, r),
                        child: Text(l10n.giftFeedbackRate),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
