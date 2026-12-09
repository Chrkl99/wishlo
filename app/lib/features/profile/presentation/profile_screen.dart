import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/wishlo_theme.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../domain/profile.dart';
import 'my_profiles_controller.dart';
import 'widgets/labels.dart';

/// Eigenes Profil: Kopf, Freunde, Kinder. Die Wunsch-Tabs folgen in Meilenstein 5.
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

    return Scaffold(
      appBar: AppBar(
        title: Text(me.handle != null ? '@${me.handle}' : l10n.navProfile),
        actions: [
          IconButton(
            key: const Key('open-friends'),
            tooltip: l10n.profileFriends,
            icon: const Icon(Icons.people_outline),
            onPressed: () => context.push(AppRoutes.friends),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(myProfilesControllerProvider.notifier).reload(),
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          children: [
            _Header(profile: me),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('edit-profile'),
                      onPressed: () => context.push(AppRoutes.editProfile),
                      child: Text(l10n.profileEdit),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => context.push(AppRoutes.friends),
                      child: Text(l10n.profileFriends),
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              key: const Key('open-my-videos'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              leading: const Icon(Icons.video_library_outlined),
              title: Text(l10n.profileMyVideos),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(AppRoutes.myVideos),
            ),
            const Divider(height: 32),
            _ChildrenSection(children: profiles.children),
            const Divider(height: 32),
            SizedBox(
              height: 160,
              child: EmptyState(
                icon: Icons.favorite_border,
                message: l10n.profileWishesComing,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final days = profile.birthday?.daysUntilNext(DateTime.now());
    return Column(
      children: [
        ProfileAvatar(
          name: profile.name,
          avatarUrl: profile.avatarUrl,
          avatarPreset: profile.avatarPreset,
          radius: 44,
        ),
        const SizedBox(height: 12),
        Text(profile.name, style: theme.textTheme.headlineMedium),
        if (profile.bio != null) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(profile.bio!, textAlign: TextAlign.center),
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
          ),
      ],
    );
  }
}
