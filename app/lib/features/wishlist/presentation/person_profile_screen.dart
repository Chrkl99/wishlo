import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/app_failure_message.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/widgets/empty_state.dart';
import '../../chat/presentation/chat_controller.dart';
import '../../profile/presentation/my_profiles_controller.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../search/presentation/earmarks_screen.dart';
import '../../search/presentation/widgets/suggestions_view.dart';
import 'widgets/profile_tabs.dart';
import 'widgets/wishlist_pane.dart';
import 'wishlist_controller.dart';

/// Wunschprofil einer anderen Person: Wünsche mit Filtern und Schenken,
/// "Hab ich schon", ihre Videos und weitere Vorschläge. Was reserviert ist, sieht der Inhaber nie.
class PersonProfileScreen extends ConsumerWidget {
  const PersonProfileScreen({required this.profileId, super.key});

  final String profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final overview = ref.watch(profileOverviewProvider(profileId));
    return overview.when(
      loading: () => Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: Icons.person_off_outlined,
          message: AppFailure.from(e).message(l10n),
        ),
      ),
      data: (p) => DefaultTabController(
        length: p.isMe ? 3 : 4,
        child: Scaffold(
          appBar: AppBar(
            title: Text(p.handle != null ? '@${p.handle}' : p.name),
            actions: [
              // Kinder chatten nicht (weder als Empfänger noch im Kindermodus)
              if (!p.isMe &&
                  !p.isChild &&
                  !(ref.watch(activeProfileProvider)?.isChild ?? false))
                IconButton(
                  key: const Key('person-message'),
                  tooltip: l10n.chatMessageButton,
                  icon: const Icon(Icons.chat_bubble_outline),
                  onPressed: () async {
                    final router = GoRouter.of(context);
                    try {
                      final id = await ref
                          .read(chatActionsProvider.notifier)
                          .startDirect(p.id);
                      await router.push(AppRoutes.chat(id));
                    } catch (e) {
                      if (context.mounted) showFailure(context, e);
                    }
                  },
                ),
            ],
          ),
          body: NestedScrollView(
            headerSliverBuilder: (context, _) => [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: ProfileHeader(
                    name: p.name,
                    avatarUrl: p.avatarUrl,
                    avatarPreset: p.avatarPreset,
                    bio: p.bio,
                    birthday: p.birthday,
                  ),
                ),
              ),
              if (!p.isMe)
                SliverToBoxAdapter(
                  child: EarmarksForPerson(profileId: p.id, name: p.name),
                ),
              SliverPersistentHeader(
                pinned: true,
                delegate: TabBarHeader(
                  TabBar(
                    isScrollable: !p.isMe,
                    tabAlignment: p.isMe ? null : TabAlignment.start,
                    tabs: [
                      Tab(text: l10n.wishTabWishes),
                      Tab(text: l10n.wishTabOwned),
                      Tab(text: l10n.wishTabVideos),
                      if (!p.isMe)
                        Tab(
                          key: const Key('tab-suggestions'),
                          text: l10n.wishTabSuggestions,
                        ),
                    ],
                  ),
                  color: Theme.of(context).colorScheme.surface,
                ),
              ),
            ],
            body: TabBarView(
              children: [
                WishlistPane(
                  profileId: p.id,
                  ownerName: p.name,
                  isManager: p.isManager,
                  isChild: p.isChild,
                  birthday: p.birthday,
                ),
                OwnedView(profileId: p.id, isOwn: p.isMe),
                CreatorVideosView(profileId: p.id),
                if (!p.isMe) SuggestionsView(profileId: p.id, name: p.name),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
