import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/money.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../../profile/presentation/friends_controller.dart';
import '../../profile/presentation/my_profiles_controller.dart';
import '../../search/domain/search_models.dart';
import '../../search/presentation/search_controller.dart';
import '../../search/presentation/widgets/search_widgets.dart';
import '../../wishlist/domain/wish.dart';
import '../../wishlist/presentation/wishlist_controller.dart';
import 'start_group_sheet.dart';

/// Wen man beschenken kann: Freunde, eigene Kinder und Kontakte ohne App.
class _Recipient {
  const _Recipient(this.id, this.name, {this.avatarUrl, this.avatarPreset});

  final String id;
  final String name;
  final String? avatarUrl;
  final String? avatarPreset;
}

/// Neue Geschenkgruppe aus dem Tab "Gruppen": erst die Person wählen, dann
/// aus ihren Wünschen und meinen Ideen für sie das Geschenk.
Future<void> showNewGroupSheet(BuildContext context) async {
  final picked = await showModalBottomSheet<_Pick>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const _NewGroupSheet(),
  );
  if (picked == null || !context.mounted) return;
  await StartGroupSheet.show(
    context,
    itemId: picked.itemId,
    giftTitle: picked.title,
    recipientName: picked.recipient.name,
    recipientProfileId: picked.recipient.id,
    priceCents: picked.priceCents,
  );
}

class _Pick {
  const _Pick(this.recipient, this.itemId, this.title, this.priceCents);

  final _Recipient recipient;
  final String itemId;
  final String title;
  final int? priceCents;
}

class _NewGroupSheet extends ConsumerStatefulWidget {
  const _NewGroupSheet();

  @override
  ConsumerState<_NewGroupSheet> createState() => _NewGroupSheetState();
}

class _NewGroupSheetState extends ConsumerState<_NewGroupSheet> {
  _Recipient? _for;

  @override
  Widget build(BuildContext context) {
    final who = _for;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      child: who == null
          ? _PersonStep(onPick: (r) => setState(() => _for = r))
          : _GiftStep(
              recipient: who,
              onBack: () => setState(() => _for = null),
            ),
    );
  }
}

class _PersonStep extends ConsumerWidget {
  const _PersonStep({required this.onPick});

  final ValueChanged<_Recipient> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final mine = ref.watch(myProfilesControllerProvider).value;
    final friends = ref.watch(friendsControllerProvider).value?.friends ?? [];
    final people = [
      for (final f in friends)
        _Recipient(
          f.profileId,
          f.name,
          avatarUrl: f.avatarUrl,
          avatarPreset: f.avatarPreset,
        ),
      if (mine != null)
        for (final p in [...mine.children, ...mine.contacts])
          _Recipient(
            p.id,
            p.name,
            avatarUrl: p.avatarUrl,
            avatarPreset: p.avatarPreset,
          ),
    ];
    return Column(
      key: const Key('new-group-person'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
          child: Text(l10n.newGroupTitle, style: theme.textTheme.titleLarge),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          child: Text(l10n.newGroupWho, style: theme.textTheme.bodyMedium),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 16),
            children: [
              for (final p in people)
                ListTile(
                  key: Key('new-group-for-${p.id}'),
                  leading: ProfileAvatar(
                    name: p.name,
                    avatarUrl: p.avatarUrl,
                    avatarPreset: p.avatarPreset,
                  ),
                  title: Text(p.name),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => onPick(p),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GiftStep extends ConsumerWidget {
  const _GiftStep({required this.recipient, required this.onBack});

  final _Recipient recipient;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lists = ref.watch(wishlistsProvider(recipient.id)).value ?? [];
    final wishes = <Wish>[
      for (final list in lists)
        ...?ref.watch(wishItemsProvider(list.id, const WishFilter())).value,
    ];
    // Doppelte (gleicher Wunsch auf mehreren Listen) nur einmal zeigen
    final seen = <String>{};
    final uniqueWishes = [
      for (final w in wishes)
        if (seen.add(w.productId)) w,
    ];
    final ideas = [
      for (final e in ref.watch(myEarmarksProvider).value ?? <MyEarmark>[])
        if (e.forProfileId == recipient.id) e,
    ];
    String? price(int? cents) => cents == null
        ? null
        : l10n.feedPriceFrom(formatCentsIn(context, cents));

    Widget section(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 4),
      child: Text(text, style: theme.textTheme.titleSmall),
    );

    return Column(
      key: const Key('new-group-gift'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 24, 0),
          child: Row(
            children: [
              IconButton(
                key: const Key('new-group-back'),
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back),
              ),
              ProfileAvatar(
                name: recipient.name,
                avatarUrl: recipient.avatarUrl,
                avatarPreset: recipient.avatarPreset,
                radius: 16,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.newGroupGiftFor(recipient.name),
                  style: theme.textTheme.titleLarge,
                ),
              ),
            ],
          ),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 16),
            children: [
              section(l10n.newGroupWishes(recipient.name)),
              if (uniqueWishes.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    l10n.newGroupNoWishes(recipient.name),
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              for (final w in uniqueWishes)
                ListTile(
                  key: Key('new-group-wish-${w.itemId}'),
                  leading: ProductThumb(
                    imageUrl: w.imageUrl,
                    categorySlug: w.categorySlug,
                    size: 44,
                  ),
                  title: Text(w.title),
                  subtitle: Text(
                    [
                      ?price(w.priceFromCents),
                      if (w.status == WishStatus.group) l10n.newGroupHasGroup,
                    ].join(' · '),
                  ),
                  trailing: const Icon(Icons.redeem),
                  onTap: () => Navigator.of(
                    context,
                  ).pop(_Pick(recipient, w.itemId, w.title, w.priceFromCents)),
                ),
              section(l10n.newGroupIdeas),
              if (ideas.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    l10n.newGroupNoIdeas(recipient.name),
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              for (final e in ideas)
                ListTile(
                  key: Key('new-group-idea-${e.id}'),
                  leading: ProductThumb(
                    imageUrl: e.productImageUrl,
                    categorySlug: null,
                    size: 44,
                  ),
                  title: Text(e.productTitle),
                  subtitle: price(e.priceFromCents) == null
                      ? null
                      : Text(price(e.priceFromCents)!),
                  trailing: const Icon(Icons.lightbulb_outline),
                  onTap: () => Navigator.of(context).pop(
                    _Pick(
                      recipient,
                      'earmark:${e.id}',
                      e.productTitle,
                      e.priceFromCents,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
