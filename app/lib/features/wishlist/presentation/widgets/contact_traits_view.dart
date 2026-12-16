import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../profile/domain/traits.dart';
import '../../../profile/presentation/traits_controller.dart';

/// Profil ohne App (z. B. Mama): der Steckbrief steht nicht dauerhaft im
/// Profil. Fehlt er, erinnert ein Hinweis daran; sonst gibt es nur den
/// Weg zu den Ideen in Entdecken. Bearbeiten über das Symbol oben rechts.
class ContactTraitsBanner extends ConsumerWidget {
  const ContactTraitsBanner({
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
    final traits = ref.watch(profileTraitsProvider(profileId)).value;
    if (traits == null) return const SizedBox.shrink();
    if (traits.length < minTraits) {
      return Card(
        key: const Key('contact-traits-empty'),
        margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.assignment_outlined,
                    color: theme.colorScheme.outline,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.contactTraitsBanner(name),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  key: const Key('contact-traits-fill'),
                  onPressed: () => context.push(AppRoutes.traits(profileId)),
                  child: Text(l10n.traitsFill),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: OutlinedButton.icon(
        key: const Key('contact-discover'),
        onPressed: () {
          ref.read(feedFocusProvider.notifier).focus(profileId);
          context.go(AppRoutes.feed);
        },
        icon: const Icon(Icons.swipe_vertical_outlined),
        label: Text(l10n.contactDiscoverIdeas(name)),
      ),
    );
  }
}
