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
import '../../profile/domain/friend.dart';
import '../../profile/presentation/friends_controller.dart';
import '../../profile/presentation/my_profiles_controller.dart';
import '../../profile/presentation/widgets/profile_switcher.dart';
import '../domain/feed_item.dart';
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

  /// Mit gewähltem Freund: seine Wünsche oder was ihm gefallen könnte.
  var _friendMode = FriendFeedMode.wishes;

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
                          '${tab == FeedTab.friends ? '$_friendId-${_friendMode.name}' : ''}',
                        ),
                        profile: profile,
                        tab: tab,
                        friendId: tab == FeedTab.friends ? _friendId : null,
                        friendMode: tab == FeedTab.friends && _friendId != null
                            ? _friendMode
                            : null,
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
                        mode: _friendMode,
                        onSelected: (id) => setState(() {
                          _friendId = id;
                          _friendMode = FriendFeedMode.wishes;
                        }),
                        onMode: (m) => setState(() => _friendMode = m),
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
    this.friendMode,
    super.key,
  });

  final Profile profile;
  final FeedTab tab;
  final String? friendId;
  final FriendFeedMode? friendMode;
  final bool active;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final provider = feedControllerProvider(
      profile.id,
      tab,
      friendId: friendId,
      friendMode: friendMode,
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
    return switch (feed) {
      AsyncData(:final value) when value.items.isEmpty => EmptyState(
        icon: tab == FeedTab.friends
            ? Icons.people_outline
            : Icons.auto_awesome,
        message: friendName != null
            ? (friendMode == FriendFeedMode.mightLike
                  ? l10n.feedFriendMightEmpty(friendName)
                  : l10n.feedFriendEmpty(friendName))
            : tab == FeedTab.friends
            ? l10n.feedEmptyFriends
            : l10n.feedEmptyForYou,
        action: friendId != null
            ? FilledButton.tonal(
                onPressed: () => context.push(AppRoutes.person(friendId!)),
                child: Text(l10n.feedToProfile(friendName ?? '')),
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
        friendMode: friendMode,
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
/// vielen Freunden). Gewählt: "Das wünscht sich X" oder "Das könnte X
/// gefallen", plus Sprung zu seinem Profil.
class _FriendStrip extends ConsumerWidget {
  const _FriendStrip({
    required this.selected,
    required this.mode,
    required this.onSelected,
    required this.onMode,
  });

  final String? selected;
  final FriendFeedMode mode;
  final ValueChanged<String?> onSelected;
  final ValueChanged<FriendFeedMode> onMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final friends = ref.watch(friendsControllerProvider).value?.friends ?? [];
    if (friends.isEmpty) return const SizedBox.shrink();
    final current = friends.where((f) => f.profileId == selected).firstOrNull;
    const side = BorderSide(color: Colors.white24);
    return Padding(
      key: const Key('friend-strip'),
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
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
            side: side,
            onPressed: () async {
              final picked = await _pickFriend(context, friends, selected);
              if (picked != null) onSelected(picked.isEmpty ? null : picked);
            },
          ),
          if (current != null) ...[
            ActionChip(
              key: const Key('friend-open-profile'),
              avatar: const Icon(
                Icons.card_giftcard,
                size: 18,
                color: Colors.white,
              ),
              label: Text(l10n.feedToProfile(current.name)),
              backgroundColor: Colors.black54,
              labelStyle: const TextStyle(color: Colors.white),
              side: side,
              onPressed: () =>
                  context.push(AppRoutes.person(current.profileId)),
            ),
            for (final (m, key, text, icon) in [
              (
                FriendFeedMode.wishes,
                'friend-mode-wishes',
                l10n.feedModeWishes(current.name),
                Icons.redeem,
              ),
              (
                FriendFeedMode.mightLike,
                'friend-mode-might',
                l10n.feedModeMightLike(current.name),
                Icons.auto_awesome,
              ),
            ])
              ChoiceChip(
                key: Key(key),
                avatar: Icon(
                  icon,
                  size: 16,
                  color: mode == m ? Colors.black : Colors.white,
                ),
                showCheckmark: false,
                label: Text(text),
                selected: mode == m,
                selectedColor: Colors.white,
                backgroundColor: Colors.black54,
                labelStyle: TextStyle(
                  color: mode == m ? Colors.black : Colors.white,
                  fontWeight: FontWeight.w600,
                ),
                side: side,
                onSelected: (_) => onMode(m),
              ),
          ],
        ],
      ),
    );
  }
}

/// Freundesliste mit Suche. Ergebnis: Profil-ID, '' für "Alle", null = abgebrochen.
Future<String?> _pickFriend(
  BuildContext context,
  List<FriendSummary> friends,
  String? selected,
) => showModalBottomSheet<String>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) => _FriendPicker(friends: friends, selected: selected),
);

class _FriendPicker extends StatefulWidget {
  const _FriendPicker({required this.friends, required this.selected});

  final List<FriendSummary> friends;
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
    final shown = [
      for (final f in widget.friends)
        if (q.isEmpty ||
            f.name.toLowerCase().contains(q) ||
            (f.handle ?? '').toLowerCase().contains(q))
          f,
    ];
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
                  for (final f in shown)
                    ListTile(
                      key: Key('friend-${f.profileId}'),
                      leading: ProfileAvatar(
                        name: f.name,
                        avatarUrl: f.avatarUrl,
                        avatarPreset: f.avatarPreset,
                      ),
                      title: Text(f.name),
                      subtitle: f.handle == null ? null : Text('@${f.handle}'),
                      trailing: f.profileId == widget.selected
                          ? const Icon(Icons.check)
                          : null,
                      onTap: () => Navigator.of(context).pop(f.profileId),
                    ),
                  if (shown.isEmpty)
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
