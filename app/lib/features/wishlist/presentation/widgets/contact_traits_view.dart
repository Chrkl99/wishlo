import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/app_failure_message.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../profile/domain/traits.dart';
import '../../../profile/presentation/traits_controller.dart';
import '../../../profile/presentation/widgets/trait_labels.dart';

/// Profil ohne App (z. B. Mama): kein "könnte gefallen" als Liste. Man füllt
/// einen Steckbrief aus und wischt dann in Entdecken durch das, was sich
/// Leute mit denselben Eigenschaften wünschen.
class ContactTraitsView extends ConsumerWidget {
  const ContactTraitsView({
    required this.profileId,
    required this.name,
    super.key,
  });

  final String profileId;
  final String name;

  void _discover(BuildContext context, WidgetRef ref) {
    ref.read(feedFocusProvider.notifier).focus(profileId);
    context.go(AppRoutes.feed);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ref
        .watch(profileTraitsProvider(profileId))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => EmptyState(
            icon: Icons.error_outline,
            message: AppFailure.from(e).message(l10n),
          ),
          data: (traits) {
            final edit = OutlinedButton.icon(
              key: const Key('contact-traits-edit'),
              onPressed: () => context.push(AppRoutes.traits(profileId)),
              icon: const Icon(Icons.edit_note),
              label: Text(traits.isEmpty ? l10n.traitsFill : l10n.traitsEdit),
            );
            if (traits.length < minTraits) {
              return ListView(
                key: const Key('contact-traits-empty'),
                padding: const EdgeInsets.all(24),
                children: [
                  Icon(
                    Icons.assignment_outlined,
                    size: 40,
                    color: theme.colorScheme.outline,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.contactTraitsEmpty(name),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: FilledButton.icon(
                      key: const Key('contact-traits-fill'),
                      onPressed: () =>
                          context.push(AppRoutes.traits(profileId)),
                      icon: const Icon(Icons.edit_note),
                      label: Text(l10n.traitsFill),
                    ),
                  ),
                ],
              );
            }
            return ListView(
              key: const Key('contact-traits'),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                FilledButton.icon(
                  key: const Key('contact-discover'),
                  onPressed: () => _discover(context, ref),
                  icon: const Icon(Icons.swipe_vertical_outlined),
                  label: Text(l10n.contactDiscoverIdeas(name)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
                  child: Text(
                    l10n.contactDiscoverHint,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                for (final q in traitQuestions)
                  if (traits.where((t) => t.startsWith('${q.id}:'))
                      case final answers when answers.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            traitQuestionLabel(l10n, q.id),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.outline,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final a in answers)
                                Chip(label: Text(traitLabel(l10n, a))),
                            ],
                          ),
                        ],
                      ),
                    ),
                Center(child: edit),
              ],
            );
          },
        );
  }
}
