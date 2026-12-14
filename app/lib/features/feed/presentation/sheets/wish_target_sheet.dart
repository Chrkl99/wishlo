import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../wishlist/domain/wish.dart';
import '../../../wishlist/presentation/wishlist_controller.dart';

/// Wohin mit dem Wunsch? Standardliste, eine eigene Liste oder eine neue
/// Liste für einen Anlass.
sealed class WishTarget {
  const WishTarget();
}

class WishTargetList extends WishTarget {
  const WishTargetList(this.list);
  final Wishlist list;
}

class WishTargetNew extends WishTarget {
  const WishTargetNew();
}

Future<WishTarget?> showWishTarget(BuildContext context, String profileId) =>
    showModalBottomSheet<WishTarget>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _WishTargetSheet(profileId: profileId),
    );

class _WishTargetSheet extends ConsumerWidget {
  const _WishTargetSheet({required this.profileId});

  final String profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lists = ref.watch(wishlistsProvider(profileId)).value;
    return SafeArea(
      child: Column(
        key: const Key('wish-target'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(
              l10n.wishTargetTitle,
              style: theme.textTheme.titleLarge,
            ),
          ),
          if (lists == null)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            for (final l in [
              ...lists.where((l) => l.isDefault),
              ...lists.where((l) => !l.isDefault),
            ])
              ListTile(
                key: Key('wish-target-${l.id}'),
                leading: Icon(
                  l.isDefault
                      ? Icons.favorite_border
                      : l.eventDate != null
                      ? Icons.celebration_outlined
                      : Icons.list_alt,
                ),
                title: Text(l.title ?? l10n.wishDefaultListTitle),
                subtitle: Text(
                  l.isDefault
                      ? l10n.wishTargetDefaultHint
                      : l10n.wishTargetListHint(l.itemCount),
                ),
                onTap: () => Navigator.of(context).pop(WishTargetList(l)),
              ),
          const Divider(),
          ListTile(
            key: const Key('wish-target-new'),
            leading: const Icon(Icons.add),
            title: Text(l10n.wishTargetNew),
            subtitle: Text(l10n.wishTargetNewHint),
            onTap: () => Navigator.of(context).pop(const WishTargetNew()),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
