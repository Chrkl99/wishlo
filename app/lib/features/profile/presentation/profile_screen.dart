import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/wishlo_theme.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../../search/presentation/earmarks_screen.dart';
import '../../upload/presentation/my_videos_screen.dart';
import '../../wishlist/domain/wish.dart';
import '../../wishlist/presentation/widgets/profile_tabs.dart';
import '../../wishlist/presentation/widgets/wish_sheets.dart';
import '../../wishlist/presentation/widgets/wishlist_pane.dart';
import '../../wishlist/presentation/wishlist_controller.dart';
import '../domain/birthday.dart';
import '../domain/profile.dart';
import 'my_profiles_controller.dart';
import 'widgets/labels.dart';
import 'widgets/occasions_view.dart';

enum _Section { me, friends }

/// Eigenes Profil, klar getrennt:
/// - "Für mich": Wünsche / Hab ich schon / Meine Videos / Gespeichert
/// - "Für Freunde": anstehende Anlässe (nächste oben) und Vormerkungen.
/// Kinderprofile stecken oben rechts hinter einem kleinen Knopf.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  var _section = _Section.me;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profiles = ref.watch(myProfilesControllerProvider).value;
    if (profiles == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final me = profiles.main;
    final overview = ref.watch(profileOverviewProvider(me.id)).value;
    final views = overview?.views30d;
    final forMe = _section == _Section.me;

    return DefaultTabController(
      key: ValueKey(_section),
      length: forMe ? 4 : 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(me.handle != null ? '@${me.handle}' : l10n.navProfile),
          actions: [
            _ChildrenButton(children: profiles.children),
            IconButton(
              key: const Key('open-friends'),
              tooltip: l10n.profileFriends,
              icon: const Icon(Icons.people_outline),
              onPressed: () => context.push(AppRoutes.friends),
            ),
            IconButton(
              key: const Key('open-settings'),
              tooltip: l10n.settingsTitle,
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => context.push(AppRoutes.settings),
            ),
          ],
        ),
        body: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ProfileHeader(
                      name: me.name,
                      avatarUrl: me.avatarUrl,
                      avatarPreset: me.avatarPreset,
                      bio: me.bio,
                      birthday: me.birthday,
                    ),
                    if (overview != null)
                      ProfileCounts(
                        overview: overview,
                        onFriends: () => context.push(AppRoutes.friends),
                      ),
                    if (views != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          l10n.wishViews(views),
                          key: const Key('profile-views'),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              key: const Key('edit-profile'),
                              onPressed: () =>
                                  context.push(AppRoutes.editProfile),
                              child: Text(l10n.profileEdit),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton.icon(
                              key: const Key('share-my-list'),
                              onPressed: () => quickShareWishlist(
                                context,
                                ref,
                                profileId: me.id,
                                ownerName: me.name,
                              ),
                              icon: const Icon(Icons.ios_share),
                              label: Text(l10n.shareMyList),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                      child: SegmentedButton<_Section>(
                        key: const Key('profile-section'),
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment(
                            value: _Section.me,
                            icon: const Icon(Icons.person_outline),
                            label: Text(
                              l10n.profileSectionMe,
                              key: const Key('section-me'),
                            ),
                          ),
                          ButtonSegment(
                            value: _Section.friends,
                            icon: const Icon(Icons.redeem_outlined),
                            label: Text(
                              l10n.profileSectionFriends,
                              key: const Key('section-friends'),
                            ),
                          ),
                        ],
                        selected: {_section},
                        onSelectionChanged: (s) =>
                            setState(() => _section = s.first),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: TabBarHeader(
                TabBar(
                  isScrollable: forMe,
                  tabAlignment: forMe ? TabAlignment.start : null,
                  tabs: forMe
                      ? [
                          Tab(text: l10n.wishTabWishes),
                          Tab(text: l10n.wishTabOwned),
                          Tab(
                            key: const Key('tab-my-videos'),
                            text: l10n.wishTabMyVideos,
                          ),
                          Tab(
                            key: const Key('tab-saved'),
                            text: l10n.wishTabSaved,
                          ),
                        ]
                      : [
                          Tab(
                            key: const Key('tab-occasions'),
                            text: l10n.occasionsTab,
                          ),
                          Tab(
                            key: const Key('tab-earmarks'),
                            text: l10n.wishTabEarmarks,
                          ),
                        ],
                ),
                color: Theme.of(context).colorScheme.surface,
              ),
            ),
          ],
          body: TabBarView(
            children: forMe
                ? [
                    WishlistPane(
                      profileId: me.id,
                      ownerName: me.name,
                      isManager: true,
                    ),
                    OwnedView(profileId: me.id, isOwn: true),
                    const MyVideosView(),
                    SavedView(profileId: me.id),
                  ]
                : const [OccasionsView(), EarmarksView()],
          ),
        ),
      ),
    );
  }
}

/// Zähler im Profilkopf: Freunde, Follower, Folge ich.
class ProfileCounts extends StatelessWidget {
  const ProfileCounts({required this.overview, this.onFriends, super.key});

  final ProfileOverview overview;
  final VoidCallback? onFriends;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget count(String key, int n, String label, [VoidCallback? onTap]) =>
        Expanded(
          child: InkWell(
            key: Key(key),
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  Text(
                    formatCount(context, n),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(label, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 10, 32, 0),
      child: Row(
        children: [
          count(
            'count-friends',
            overview.friendCount,
            l10n.profileCountFriends,
            onFriends,
          ),
          count(
            'count-followers',
            overview.followerCount,
            l10n.profileCountFollowers,
          ),
          count(
            'count-following',
            overview.followingCount,
            l10n.profileCountFollowing,
          ),
        ],
      ),
    );
  }
}

/// Kurze Zahl: 48200 → "48.200" (de).
String formatCount(BuildContext context, int n) {
  final s = n.toString();
  final sep = Localizations.localeOf(context).languageCode == 'de' ? '.' : ',';
  final out = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) out.write(sep);
    out.write(s[i]);
  }
  return out.toString();
}

/// Angeheftete Tab-Leiste unter einem scrollenden Kopf.
class TabBarHeader extends SliverPersistentHeaderDelegate {
  TabBarHeader(this.tabBar, {required this.color});

  final TabBar tabBar;
  final Color color;

  @override
  double get minExtent => tabBar.preferredSize.height;
  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) =>
      ColoredBox(color: color, child: tabBar);

  @override
  bool shouldRebuild(TabBarHeader old) =>
      old.tabBar != tabBar || old.color != color;
}

/// Kopf eines Profils (eigenes, Kind oder fremdes).
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    required this.name,
    this.avatarUrl,
    this.avatarPreset,
    this.bio,
    this.birthday,
    this.subtitle,
    this.ringColor,
    super.key,
  });

  final String name;
  final String? avatarUrl;
  final String? avatarPreset;
  final String? bio;
  final Birthday? birthday;
  final String? subtitle;
  final Color? ringColor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final days = birthday?.daysUntilNext(DateTime.now());
    return Column(
      children: [
        ProfileAvatar(
          name: name,
          avatarUrl: avatarUrl,
          avatarPreset: avatarPreset,
          radius: 44,
          ringColor: ringColor,
        ),
        const SizedBox(height: 12),
        Text(name, style: theme.textTheme.headlineMedium),
        if (subtitle != null)
          Text(subtitle!, style: theme.textTheme.bodyMedium),
        if (bio != null) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(bio!, textAlign: TextAlign.center),
          ),
        ],
        if (days != null) ...[
          const SizedBox(height: 8),
          Chip(
            avatar: const Icon(Icons.cake_outlined, size: 18),
            label: Text(days == 0 ? l10n.birthdayToday : l10n.birthdayIn(days)),
          ),
        ],
      ],
    );
  }
}

/// Kleiner Knopf oben rechts: Kinderprofile öffnen oder anlegen.
class _ChildrenButton extends StatelessWidget {
  const _ChildrenButton({required this.children});

  final List<Profile> children;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ring = WishloTheme.of(context).kidModeFrame;
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: InkWell(
        key: const Key('open-children'),
        borderRadius: BorderRadius.circular(20),
        onTap: () => _ChildrenSheet.show(context, children),
        child: Tooltip(
          message: l10n.childrenTooltip,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: children.isEmpty
                ? const Icon(Icons.child_care)
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final c in children.take(3))
                        Padding(
                          padding: const EdgeInsets.only(right: 2),
                          child: ProfileAvatar(
                            name: c.name,
                            avatarPreset: c.avatarPreset,
                            radius: 13,
                            ringColor: ring,
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _ChildrenSheet extends StatelessWidget {
  const _ChildrenSheet({required this.children});

  final List<Profile> children;

  static Future<void> show(BuildContext context, List<Profile> children) =>
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (_) => _ChildrenSheet(children: children),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    void go(String route) {
      final router = GoRouter.of(context);
      Navigator.of(context).pop();
      router.push(route);
    }

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(
              l10n.profileChildren,
              style: theme.textTheme.titleLarge,
            ),
          ),
          if (children.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Text(l10n.profileNoChildren),
            ),
          for (final child in children)
            ListTile(
              key: Key('child-${child.id}'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              leading: ProfileAvatar(
                name: child.name,
                avatarPreset: child.avatarPreset,
                ringColor: WishloTheme.of(context).kidModeFrame,
              ),
              title: Text(child.name),
              subtitle: child.ageGroup == null
                  ? null
                  : Text(ageGroupLabel(l10n, child.ageGroup!)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => go(AppRoutes.child(child.id)),
            ),
          ListTile(
            key: const Key('add-child'),
            contentPadding: const EdgeInsets.symmetric(horizontal: 24),
            leading: const Icon(Icons.add),
            title: Text(l10n.profileAddChild),
            onTap: () => go(AppRoutes.addChild),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
