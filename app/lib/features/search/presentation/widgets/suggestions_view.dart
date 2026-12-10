import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/app_failure_message.dart';
import '../../../../core/format/money.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../domain/search_models.dart';
import '../search_controller.dart';
import 'search_widgets.dart';

/// Tab "Vorschläge" im Profil einer anderen Person: Geschenke, die sie sich
/// nicht gewünscht hat, die aber zu ihren Likes, Wünschen und zufriedenen
/// "Hab ich schon" passen. Die Person selbst sieht das nie.
class SuggestionsView extends ConsumerWidget {
  const SuggestionsView({
    required this.profileId,
    required this.name,
    super.key,
  });

  final String profileId;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return ref
        .watch(giftSuggestionsProvider(profileId))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => EmptyState(
            icon: Icons.error_outline,
            message: AppFailure.from(e).message(l10n),
          ),
          data: (items) => items.isEmpty
              ? EmptyState(
                  icon: Icons.lightbulb_outline,
                  message: l10n.suggestionsEmpty,
                )
              : ListView(
                  key: const PageStorageKey('suggestions'),
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Text(
                        l10n.suggestionsIntro(name),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    for (final s in items) _SuggestionTile(s, name: name),
                  ],
                ),
        );
  }
}

class _SuggestionTile extends StatelessWidget {
  const _SuggestionTile(this.s, {required this.name});

  final GiftSuggestion s;
  final String name;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final g = s.gift;
    final look = fitLook(
      context,
      GiftFit(verdict: s.verdict, name: name, reasons: s.reasons),
    );
    final reasons = [for (final r in s.reasons) ?fitReasonText(l10n, r)];
    return ListTile(
      key: Key('suggestion-${g.productId}'),
      leading: ProductThumb(
        imageUrl: g.imageUrl ?? g.thumbnailUrl,
        categorySlug: g.categorySlug,
      ),
      title: Text(g.title),
      isThreeLine: reasons.isNotEmpty,
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            [
              ?g.brand,
              if (g.priceFromCents != null)
                l10n.feedPriceFrom(
                  formatCentsIn(
                    context,
                    g.priceFromCents!,
                    currency: g.currency,
                  ),
                ),
            ].join(' · '),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Icon(look.icon, size: 14, color: look.color),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  reasons.isEmpty ? look.text : reasons.join(' · '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: look.color),
                ),
              ),
            ],
          ),
        ],
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push(AppRoutes.product(g.productId)),
    );
  }
}
