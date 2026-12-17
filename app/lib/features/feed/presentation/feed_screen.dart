import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/top_switch.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/errors/app_failure_message.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../creator/presentation/creator_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state.dart';
import '../../profile/domain/profile.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../../profile/domain/friend.dart';
import '../../profile/domain/traits.dart';
import '../../profile/presentation/friends_controller.dart';
import '../../profile/presentation/traits_controller.dart';
import '../../profile/presentation/my_profiles_controller.dart';
import '../domain/feed_item.dart';
import '../domain/price_band.dart';
import 'feed_controller.dart';
import 'widgets/feed_page_view.dart';

/// Vertikaler Video-Feed mit den Tabs "Für dich" und "Freunde".
/// Profilwechsel gibt es im Profil; Ton an/aus per Tippen aufs Video.
class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});

  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  FeedTab _tab = FeedTab.forYou;

  /// Im Tab "Freunde": nur dieser Freund (null = alle). Was ihm gefällt
  /// und was ihm gefallen könnte, steht direkt am Video.
  String? _friendId;

  /// Aus einem Profil ohne App: "Ideen für Mama entdecken".
  void _applyFocus(String? id) {
    if (id == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _tab = FeedTab.friends;
        _friendId = id;
      });
      ref.read(feedFocusProvider.notifier).clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(feedFocusProvider, (_, next) => _applyFocus(next));
    if (ref.read(feedFocusProvider) case final id?) _applyFocus(id);
    final profile = ref.watch(activeProfileProvider);
    // Nur abspielen, wenn dieser Bereich der App sichtbar ist
    final visible = TickerMode.valuesOf(context).enabled;

    return Theme(
      data: AppTheme.dark(),
      child: Builder(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            children: [
              if (profile == null)
                const Center(child: CircularProgressIndicator())
              else
                IndexedStack(
                  index: _tab.index,
                  children: [
                    for (final tab in FeedTab.values)
                      _FeedTabBody(
                        key: ValueKey(
                          '${profile.id}-${tab.name}-'
                          '${tab == FeedTab.friends ? _friendId : ''}',
                        ),
                        profile: profile,
                        tab: tab,
                        friendId: tab == FeedTab.friends ? _friendId : null,
                        active: visible && tab == _tab,
                      ),
                  ],
                ),
              SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        children: [
                          // ＋ nur für angenommene Creator und das Wishlo-Team
                          if (profile == null ||
                              profile.isChild ||
                              !ref.watch(canUploadProvider))
                            const SizedBox(width: 48)
                          else
                            IconButton(
                              key: const Key('feed-upload'),
                              visualDensity: VisualDensity.compact,
                              tooltip: AppLocalizations.of(context).feedUpload,
                              color: Colors.white,
                              onPressed: () => context.push(AppRoutes.upload),
                              icon: const Icon(Icons.add_box_outlined),
                            ),
                          const Spacer(),
                          Flexible(
                            flex: 8,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: _TabSwitch(
                                tab: _tab,
                                onChanged: (t) => setState(() => _tab = t),
                              ),
                            ),
                          ),
                          const Spacer(),
                          const _BudgetButton(),
                          IconButton(
                            key: const Key('feed-search'),
                            visualDensity: VisualDensity.compact,
                            tooltip: AppLocalizations.of(context).searchTooltip,
                            color: Colors.white,
                            onPressed: () => context.push(AppRoutes.search),
                            icon: const Icon(Icons.search),
                          ),
                        ],
                      ),
                    ),
                    if (profile != null && profile.isContact)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Chip(
                            key: const Key('feed-for-contact'),
                            avatar: const Icon(
                              Icons.redeem,
                              size: 16,
                              color: Colors.white,
                            ),
                            label: Text(
                              AppLocalizations.of(context)
                                  .feedForContact(profile.name),
                            ),
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .tertiary
                                .withValues(alpha: 0.85),
                            labelStyle: const TextStyle(color: Colors.white),
                            side: BorderSide.none,
                          ),
                        ),
                      ),
                    if (_tab == FeedTab.friends &&
                        profile != null &&
                        !profile.isChild &&
                        !profile.isContact)
                      _FriendStrip(
                        selected: _friendId,
                        onSelected: (id) => setState(() => _friendId = id),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeedTabBody extends ConsumerWidget {
  const _FeedTabBody({
    required this.profile,
    required this.tab,
    required this.active,
    this.friendId,
    super.key,
  });

  final Profile profile;
  final FeedTab tab;
  final String? friendId;
  final bool active;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final provider = feedControllerProvider(
      profile.id,
      tab,
      friendId: friendId,
    );
    final feed = ref.watch(provider);
    final contact = friendId == null
        ? null
        : ref.watch(myProfilesControllerProvider).value?.byId(friendId);
    final isContact = contact?.isContact ?? false;
    final friendName = friendId == null
        ? null
        : isContact
        ? contact!.name
        : ref
              .watch(friendsControllerProvider)
              .value
              ?.friends
              .where((f) => f.profileId == friendId)
              .firstOrNull
              ?.name;
    final contactTraits = isContact
        ? ref.watch(profileTraitsProvider(friendId!)).value
        : null;
    final needsTraits =
        contactTraits != null && contactTraits.length < minTraits;
    final budget = ref.watch(feedBudgetProvider);
    return switch (feed) {
      AsyncData(:final value) when value.items.isEmpty && budget.isNotEmpty =>
        EmptyState(
          icon: Icons.euro,
          message: l10n.feedBudgetEmpty,
          action: FilledButton.tonal(
            key: const Key('budget-reset'),
            onPressed: () => ref.read(feedBudgetProvider.notifier).clear(),
            child: Text(l10n.feedBudgetReset),
          ),
        ),
      AsyncData(:final value) when value.items.isEmpty && isContact =>
        EmptyState(
          key: const Key('feed-contact-empty'),
          icon: Icons.assignment_outlined,
          message: needsTraits
              ? l10n.feedContactNoTraits(friendName!)
              : l10n.feedContactEmpty(friendName!),
          action: FilledButton.tonal(
            key: const Key('feed-contact-traits'),
            onPressed: () => context.push(AppRoutes.traits(friendId!)),
            child: Text(needsTraits ? l10n.traitsFill : l10n.traitsEdit),
          ),
        ),
      AsyncData(:final value) when value.items.isEmpty => EmptyState(
        icon: tab == FeedTab.friends
            ? Icons.people_outline
            : Icons.auto_awesome,
        message: friendName != null
            ? l10n.feedFriendEmpty(friendName)
            : tab == FeedTab.friends
            ? l10n.feedEmptyFriends
            : l10n.feedEmptyForYou,
        action: tab == FeedTab.friends && friendId == null && !profile.isChild
            ? FilledButton.tonal(
                onPressed: () => context.push(AppRoutes.friends),
                child: Text(l10n.feedFindFriends),
              )
            : null,
      ),
      AsyncData(:final value) => FeedPageView(
        profile: profile,
        tab: tab,
        friendId: friendId,
        state: value,
        active: active,
      ),
      AsyncError(:final error) => EmptyState(
        icon: Icons.wifi_off,
        message:
            '${l10n.feedLoadError}\n${AppFailure.from(error).message(l10n)}',
        action: FilledButton.tonal(
          onPressed: () => ref.invalidate(provider),
          child: Text(l10n.actionRetry),
        ),
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}

/// Ein Knopf "Alle ▾": öffnet die Freundesliste (mit Suche, passt auch bei
/// vielen Freunden). Gewählt: nur noch Videos zu diesem Freund.
class _FriendStrip extends ConsumerWidget {
  const _FriendStrip({required this.selected, required this.onSelected});

  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final friends = ref.watch(friendsControllerProvider).value?.friends ?? [];
    // Profile ohne App, die ich pflege: auswählbar, Ideen aus dem Steckbrief
    final contacts = [
      for (final c
          in ref.watch(myProfilesControllerProvider).value?.contacts ??
              const <Profile>[])
        FriendSummary(
          profileId: c.id,
          name: c.name,
          avatarUrl: c.avatarUrl,
          avatarPreset: c.avatarPreset,
          relation: FriendRelation.none,
        ),
    ];
    if (friends.isEmpty && contacts.isEmpty) return const SizedBox.shrink();
    final current = [
      ...friends,
      ...contacts,
    ].where((f) => f.profileId == selected).firstOrNull;
    return Padding(
      key: const Key('friend-strip'),
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ActionChip(
            key: const Key('friend-pick'),
            avatar: current == null
                ? const Icon(Icons.group, size: 18, color: Colors.white)
                : ProfileAvatar(
                    name: current.name,
                    avatarUrl: current.avatarUrl,
                    avatarPreset: current.avatarPreset,
                    radius: 12,
                  ),
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(current?.name ?? l10n.feedFriendsAll),
                const Icon(Icons.arrow_drop_down, color: Colors.white),
              ],
            ),
            backgroundColor: Colors.black54,
            labelStyle: const TextStyle(color: Colors.white),
            side: const BorderSide(color: Colors.white24),
            onPressed: () async {
              final picked = await _pickFriend(
                context,
                friends,
                contacts,
                selected,
              );
              if (picked != null) onSelected(picked.isEmpty ? null : picked);
            },
          ),
          // Klarstellen: Likes beim Stöbern zählen für mich, nicht für sie
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 4),
            child: Text(
              current == null
                  ? l10n.feedLikesForYou
                  : l10n.feedBrowsingAt(current.name),
              key: const Key('friend-likes-hint'),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                shadows: [Shadow(blurRadius: 4, color: Colors.black54)],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Freundesliste mit Suche. Ergebnis: Profil-ID, '' für "Alle", null = abgebrochen.
Future<String?> _pickFriend(
  BuildContext context,
  List<FriendSummary> friends,
  List<FriendSummary> contacts,
  String? selected,
) => showModalBottomSheet<String>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) =>
      _FriendPicker(friends: friends, contacts: contacts, selected: selected),
);

class _FriendPicker extends StatefulWidget {
  const _FriendPicker({
    required this.friends,
    required this.contacts,
    required this.selected,
  });

  final List<FriendSummary> friends;
  final List<FriendSummary> contacts;
  final String? selected;

  @override
  State<_FriendPicker> createState() => _FriendPickerState();
}

class _FriendPickerState extends State<_FriendPicker> {
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final q = _query.trim().toLowerCase().replaceFirst('@', '');
    bool matches(FriendSummary f) =>
        q.isEmpty ||
        f.name.toLowerCase().contains(q) ||
        (f.handle ?? '').toLowerCase().contains(q);
    final shown = [
      for (final f in widget.friends)
        if (matches(f)) f,
    ];
    final shownContacts = [
      for (final f in widget.contacts)
        if (matches(f)) f,
    ];
    Widget tile(FriendSummary f) => ListTile(
      key: Key('friend-${f.profileId}'),
      leading: ProfileAvatar(
        name: f.name,
        avatarUrl: f.avatarUrl,
        avatarPreset: f.avatarPreset,
      ),
      title: Text(f.name),
      subtitle: f.handle == null ? null : Text('@${f.handle}'),
      trailing: f.profileId == widget.selected ? const Icon(Icons.check) : null,
      onTap: () => Navigator.of(context).pop(f.profileId),
    );
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                l10n.feedPickFriend,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                key: const Key('friend-pick-search'),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: l10n.feedPickFriendHint,
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  if (q.isEmpty)
                    ListTile(
                      key: const Key('friend-all'),
                      leading: const CircleAvatar(child: Icon(Icons.group)),
                      title: Text(l10n.feedFriendsAll),
                      subtitle: Text(l10n.feedFriendAllHint),
                      trailing: widget.selected == null
                          ? const Icon(Icons.check)
                          : null,
                      onTap: () => Navigator.of(context).pop(''),
                    ),
                  for (final f in shown) tile(f),
                  if (shownContacts.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                      child: Text(
                        l10n.feedPickContacts,
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ),
                    for (final f in shownContacts) tile(f),
                  ],
                  if (shown.isEmpty && shownContacts.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(l10n.feedFriendNone),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Eigener Umschalter (Pille) statt Text-Tabs.
class _TabSwitch extends StatelessWidget {
  const _TabSwitch({required this.tab, required this.onChanged});

  final FeedTab tab;
  final ValueChanged<FeedTab> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TopSwitch<FeedTab>(
      onVideo: true,
      value: tab,
      onChanged: onChanged,
      segments: [
        (FeedTab.forYou, l10n.feedTabForYou, const Key('tab-for-you')),
        (FeedTab.friends, l10n.feedTabFriends, const Key('tab-friends')),
      ],
    );
  }
}

/// Budget-Filter: Knopf oben im Feed, Auswahl im Sheet (Mehrfachauswahl).
class _BudgetButton extends ConsumerWidget {
  const _BudgetButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final active = ref.watch(feedBudgetProvider).isNotEmpty;
    return IconButton(
      key: const Key('feed-budget'),
      visualDensity: VisualDensity.compact,
      tooltip: l10n.feedBudget,
      color: Colors.white,
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (_) => const _BudgetSheet(),
      ),
      icon: Badge(
        key: const Key('feed-budget-active'),
        isLabelVisible: active,
        smallSize: 8,
        child: const Icon(Icons.euro),
      ),
    );
  }
}

class _BudgetSheet extends ConsumerWidget {
  const _BudgetSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final budget = ref.watch(feedBudgetProvider);
    final notifier = ref.read(feedBudgetProvider.notifier);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.feedBudget, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(l10n.feedBudgetHint, style: theme.textTheme.bodySmall),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  key: const Key('budget-all'),
                  label: Text(l10n.feedBudgetAll),
                  selected: budget.isEmpty,
                  onSelected: (_) => notifier.clear(),
                ),
                for (final band in PriceBand.values)
                  FilterChip(
                    key: Key('budget-${band.dbValue}'),
                    label: Text(budgetLabel(l10n, band)),
                    selected: budget.contains(band),
                    onSelected: (_) => notifier.toggle(band),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String budgetLabel(AppLocalizations l10n, PriceBand band) => switch (band) {
  PriceBand.under25 => l10n.budgetUnder25,
  PriceBand.from25to50 => l10n.budget25to50,
  PriceBand.from50to100 => l10n.budget50to100,
  PriceBand.over100 => l10n.budgetOver100,
};
