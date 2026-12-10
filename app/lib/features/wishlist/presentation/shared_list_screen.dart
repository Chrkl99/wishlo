import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/app_failure_message.dart';
import '../../../core/format/money.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/wishlo_theme.dart';
import '../../../core/widgets/empty_state.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../upload/presentation/upload_labels.dart';
import 'widgets/wish_card.dart';
import 'widgets/wish_sheets.dart';
import 'wishlist_controller.dart';

/// Wunschliste, die jemand per Link geteilt hat. Wer hier ist, ist angemeldet
/// und sieht alles: Preise, Notizen, wer was schenkt, und kann reservieren.
class SharedListScreen extends ConsumerWidget {
  const SharedListScreen({required this.token, super.key});

  final String token;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final provider = sharedListProvider(token);
    final list = ref.watch(provider);

    Widget scaffold(Widget body, {String? title}) => Scaffold(
      appBar: AppBar(
        title: title == null ? null : Text(title),
        // Immer sichtbar: ob es ein „Zurück“ gibt, steht erst beim Tippen
        // fest (beim Öffnen per Link läuft noch die Übergangsanimation).
        automaticallyImplyLeading: false,
        leading: IconButton(
          key: const Key('shared-list-close'),
          tooltip: l10n.sharedListToFeed,
          icon: const Icon(Icons.close),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(AppRoutes.feed),
        ),
      ),
      body: body,
    );

    return list.when(
      loading: () => scaffold(const Center(child: CircularProgressIndicator())),
      error: (e, _) => scaffold(
        EmptyState(
          icon: Icons.cloud_off,
          message: AppFailure.from(e).message(l10n),
        ),
      ),
      data: (shared) {
        if (shared == null) {
          return scaffold(
            EmptyState(
              key: const Key('shared-list-gone'),
              icon: Icons.link_off,
              message: l10n.sharedListGone,
            ),
          );
        }
        final listTitle = shared.title ?? l10n.wishDefaultListTitle;
        return scaffold(
          title: l10n.sharedListTitle(shared.ownerName),
          RefreshIndicator(
            onRefresh: () => ref.refresh(provider.future),
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Column(
                      children: [
                        ProfileHeader(
                          name: shared.ownerName,
                          avatarUrl: shared.avatarUrl,
                          avatarPreset: shared.avatarPreset,
                          birthday: shared.birthday,
                          subtitle: listTitle,
                          ringColor: shared.isChild
                              ? WishloTheme.of(context).kidModeFrame
                              : null,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            if (shared.occasion != null)
                              Chip(
                                label: Text(
                                  occasionLabel(l10n, shared.occasion!),
                                ),
                              ),
                            if (shared.budgetCents != null)
                              Chip(
                                key: const Key('shared-budget'),
                                label: Text(
                                  l10n.wishBudget(
                                    formatCentsIn(context, shared.budgetCents!),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (!shared.canReserve)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                            child: Text(
                              shared.isChild
                                  ? l10n.wishParentsHint
                                  : l10n.sharedListOwnHint,
                              key: const Key('shared-list-own'),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (shared.items.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(
                      icon: Icons.favorite_border,
                      message: l10n.wishEmptyOther(shared.ownerName),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    sliver: SliverGrid.builder(
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 220,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 0.72,
                          ),
                      itemCount: shared.items.length,
                      itemBuilder: (context, i) {
                        final w = shared.items[i];
                        return WishCard(
                          wish: w,
                          onTap: () => WishDetailSheet.showShared(
                            context,
                            token: token,
                            itemId: w.itemId,
                            canReserve: shared.canReserve,
                            recipientName: shared.ownerName,
                            birthday: shared.birthday,
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
