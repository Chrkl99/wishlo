import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/app_failure_message.dart';
import '../../../../core/format/money.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../search/presentation/search_controller.dart';
import '../../../search/presentation/widgets/search_widgets.dart';

/// Profil ohne App (z. B. Mama): niemand liked für sie. Vorschläge entstehen
/// aus dem, was sie schon hat, und aus meinen Ideen für sie.
class ContactSuggestionsView extends ConsumerWidget {
  const ContactSuggestionsView({
    required this.profileId,
    required this.name,
    super.key,
  });

  final String profileId;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ref
        .watch(giftSuggestionsProvider(profileId))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => EmptyState(
            icon: Icons.error_outline,
            message: AppFailure.from(e).message(l10n),
          ),
          data: (all) => all.isEmpty
              ? EmptyState(
                  key: const Key('contact-suggest-empty'),
                  icon: Icons.auto_awesome_outlined,
                  message: l10n.contactSuggestEmpty(name),
                )
              : ListView(
                  key: const Key('contact-suggestions'),
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Text(
                        l10n.contactSuggestHint(name),
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    for (final s in all)
                      ListTile(
                        key: Key('contact-suggest-${s.gift.productId}'),
                        leading: ProductThumb(
                          imageUrl: s.gift.imageUrl,
                          categorySlug: s.gift.categorySlug,
                          size: 48,
                        ),
                        title: Text(
                          s.gift.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          [
                            if (s.gift.priceFromCents != null)
                              l10n.feedPriceFrom(
                                formatCentsIn(
                                  context,
                                  s.gift.priceFromCents!,
                                  currency: s.gift.currency,
                                ),
                              ),
                            ?s.reasons
                                .map((r) => fitReasonText(l10n, r))
                                .nonNulls
                                .firstOrNull,
                          ].join(' · '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () =>
                            context.push(AppRoutes.product(s.gift.productId)),
                      ),
                  ],
                ),
        );
  }
}
