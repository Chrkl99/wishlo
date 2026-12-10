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
import '../data/profile_repository.dart';
import '../domain/profile.dart';
import 'my_profiles_controller.dart';
import 'widgets/labels.dart';

/// Eigenes Profil: Kopf mit Zählern, Öffentlich-Schalter, Kinder und die Tabs
/// Wünsche / Vormerkungen / Hab ich schon / Meine Videos / Gespeichert.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final profiles = ref.watch(myProfilesControllerProvider).value;
    if (profiles == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final me = profiles.main;
    final overview = ref.watch(profileOverviewProvider(me.id)).value;
    final views = overview?.views30d;

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: Text(me.handle != null ? '@${me.handle}' : l10n.navProfile),
          actions: [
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
                padding: const EdgeInsets.only(top: 16),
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 8,
                      ),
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
                    _PublicSwitch(me: me),
                    const Divider(height: 24),
                    _ChildrenSection(children: profiles.children),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: TabBarHeader(
                TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  tabs: [
                    Tab(text: l10n.wishTabWishes),
                    Tab(
                      key: const Key('tab-earmarks'),
                      text: l10n.wishTabEarmarks,
                    ),
                    Tab(text: l10n.wishTabOwned),
                    Tab(
                      key: const Key('tab-my-videos'),
                      text: l10n.wishTabMyVideos,
                    ),
                    Tab(key: const Key('tab-saved'), text: l10n.wishTabSaved),
                  ],
                ),
                color: Theme.of(context).colorScheme.surface,
              ),
            ),
          ],
          body: TabBarView(
            children: [
              WishlistPane(
                profileId: me.id,
                ownerName: me.name,
                isManager: true,
              ),
              const EarmarksView(),
              OwnedView(profileId: me.id, isOwn: true),
              const MyVideosView(),
              SavedView(profileId: me.id),
            ],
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

/// Schalter "Öffentliches Profil" (nur Hauptprofil; Kinder nie öffentlich).
class _PublicSwitch extends ConsumerStatefulWidget {
  const _PublicSwitch({required this.me});

  final Profile me;

  @override
  ConsumerState<_PublicSwitch> createState() => _PublicSwitchState();
}

class _PublicSwitchState extends ConsumerState<_PublicSwitch> {
  bool? _pending;

  Future<void> _set(bool on) async {
    setState(() => _pending = on);
    try {
      await ref
          .read(profileRepositoryProvider)
          .updateProfile(
            widget.me.copyWith(
              visibility: on
                  ? ProfileVisibility.public
                  : ProfileVisibility.friends,
            ),
          );
      await ref.read(myProfilesControllerProvider.notifier).reload();
      ref.invalidate(profileOverviewProvider(widget.me.id));
    } finally {
      if (mounted) setState(() => _pending = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.me.isChild) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final on = _pending ?? widget.me.visibility == ProfileVisibility.public;
    return SwitchListTile(
      key: const Key('profile-public'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      secondary: Icon(on ? Icons.public : Icons.lock_outline),
      title: Text(l10n.profilePublicTitle),
      subtitle: Text(on ? l10n.profilePublicOn : l10n.profilePublicOff),
      value: on,
      onChanged: _pending == null ? _set : null,
    );
  }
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

class _ChildrenSection extends StatelessWidget {
  const _ChildrenSection({required this.children});

  final List<Profile> children;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.profileChildren,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              TextButton.icon(
                key: const Key('add-child'),
                onPressed: () => context.push(AppRoutes.addChild),
                icon: const Icon(Icons.add),
                label: Text(l10n.profileAddChild),
              ),
            ],
          ),
        ),
        if (children.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Text(
              l10n.profileNoChildren,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        for (final child in children)
          ListTile(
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
            onTap: () => context.push(AppRoutes.child(child.id)),
          ),
      ],
    );
  }
}
