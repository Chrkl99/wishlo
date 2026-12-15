import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/app_failure_message.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state.dart';
import '../../profile/domain/profile.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../../profile/presentation/friends_controller.dart';
import '../../profile/presentation/my_profiles_controller.dart';
import '../../profile/presentation/widgets/profile_switcher.dart';
import '../domain/feed_item.dart';
import '../domain/price_band.dart';
import 'feed_controller.dart';
import 'widgets/feed_page_view.dart';

/// Vertikaler Video-Feed mit den Tabs "Für dich" und "Freunde".
/// Oben links: Profilwechsel (für wen gelikt wird).
class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});

  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  FeedTab _tab = FeedTab.forYou;

  /// Im Tab "Freunde": nur dieser Freund (null = alle).
  String? _friendId;

  @override
  Widget build(BuildContext context) {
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
                          const ProfileSwitcherButton(),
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
                          const _MuteButton(),
                        ],
                      ),
                    ),
                    if (_tab == FeedTab.friends &&
                        profile != null &&
                        !profile.isChild)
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
    final friendName = friendId == null
        ? null
        : ref
              .watch(friendsControllerProvider)
              .value
              ?.friends
              .where((f) => f.profileId == friendId)
              .firstOrNull
              ?.name;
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
      AsyncData(:final value) when value.items.isEmpty => EmptyState(
        icon: tab == FeedTab.friends
            ? Icons.people_outline
            : Icons.auto_awesome,
        message: friendName != null
            ? l10n.feedFriendEmpty(friendName)
            : tab == FeedTab.friends
            ? l10n.feedEmptyFriends
            : l10n.feedEmptyForYou,
        action: friendId != null
            ? FilledButton.tonal(
                onPressed: () => context.push(AppRoutes.person(friendId!)),
                child: Text(l10n.feedFriendProfile(friendName ?? '')),
              )
            : tab == FeedTab.friends && !profile.isChild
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

/// Freunde zum Antippen: zeigt nur, was dieser Freund mag.
/// Bei Auswahl führt ein Knopf zu seinem Wunschprofil.
class _FriendStrip extends ConsumerWidget {
  const _FriendStrip({required this.selected, required this.onSelected});

  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final friends = ref.watch(friendsControllerProvider).value?.friends ?? [];
    if (friends.isEmpty) return const SizedBox.shrink();
    final current = friends.where((f) => f.profileId == selected).firstOrNull;
    Widget chip({
      required Key key,
      required Widget label,
      Widget? avatar,
      required bool on,
      required VoidCallback onTap,
    }) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        key: key,
        avatar: avatar,
        label: label,
        selected: on,
        showCheckmark: false,
        backgroundColor: Colors.black45,
        selectedColor: Colors.white,
        labelStyle: TextStyle(color: on ? Colors.black : Colors.white),
        side: const BorderSide(color: Colors.white24),
        onSelected: (_) => onTap(),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 48,
          child: ListView(
            key: const Key('friend-strip'),
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              chip(
                key: const Key('friend-all'),
                label: Text(l10n.feedFriendsAll),
                on: selected == null,
                onTap: () => onSelected(null),
              ),
              for (final f in friends)
                chip(
                  key: Key('friend-${f.profileId}'),
                  avatar: ProfileAvatar(
                    name: f.name,
                    avatarUrl: f.avatarUrl,
                    avatarPreset: f.avatarPreset,
                    radius: 12,
                  ),
                  label: Text(f.name),
                  on: f.profileId == selected,
                  onTap: () => onSelected(f.profileId),
                ),
            ],
          ),
        ),
        if (current != null)
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: ActionChip(
              key: const Key('friend-open-profile'),
              avatar: const Icon(Icons.card_giftcard, size: 18),
              label: Text(l10n.feedFriendProfile(current.name)),
              backgroundColor: Colors.black54,
              labelStyle: const TextStyle(color: Colors.white),
              side: const BorderSide(color: Colors.white24),
              onPressed: () =>
                  context.push(AppRoutes.person(current.profileId)),
            ),
          ),
      ],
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
    return SegmentedButton<FeedTab>(
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        visualDensity: VisualDensity.compact,
        backgroundColor: Colors.black38,
        foregroundColor: Colors.white,
        selectedBackgroundColor: Colors.white,
        selectedForegroundColor: Colors.black,
        side: const BorderSide(color: Colors.white24),
      ),
      segments: [
        ButtonSegment(
          value: FeedTab.forYou,
          label: Text(l10n.feedTabForYou, key: const Key('tab-for-you')),
        ),
        ButtonSegment(
          value: FeedTab.friends,
          label: Text(l10n.feedTabFriends, key: const Key('tab-friends')),
        ),
      ],
      selected: {tab},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}

class _MuteButton extends ConsumerWidget {
  const _MuteButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final muted = ref.watch(feedMutedProvider);
    return IconButton(
      key: const Key('feed-mute'),
      visualDensity: VisualDensity.compact,
      tooltip: muted ? l10n.feedUnmute : l10n.feedMute,
      color: Colors.white,
      onPressed: () => ref.read(feedMutedProvider.notifier).toggle(),
      icon: Icon(muted ? Icons.volume_off : Icons.volume_up),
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
