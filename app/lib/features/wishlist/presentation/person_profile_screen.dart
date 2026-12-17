import 'package:flutter/services.dart';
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
import '../../profile/data/profile_repository.dart';
import '../data/wishlist_repository.dart';
import '../domain/wish.dart';
import '../../search/presentation/widgets/gift_feedback.dart';
import 'widgets/contact_traits_view.dart';
import 'widgets/profile_tabs.dart';
import 'widgets/wishlist_pane.dart';
import 'wishlist_controller.dart';

/// Wunschprofil einer anderen Person: Wünsche mit Filtern und Schenken,
/// "Hab ich schon" und ihre Videos. Was reserviert ist
/// und was für sie geplant wird, sieht der Inhaber nie.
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
      data: (p) => _build(context, ref, p),
    );
  }

  Widget _build(BuildContext context, WidgetRef ref, ProfileOverview p) {
    final l10n = AppLocalizations.of(context);
    final contact = p.isContact;
    return DefaultTabController(
      length: contact ? 2 : 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(p.handle != null ? '@${p.handle}' : p.name),
          actions: [
            if (contact)
              IconButton(
                key: const Key('contact-traits-edit'),
                tooltip: l10n.traitsEdit,
                icon: const Icon(Icons.assignment_outlined),
                onPressed: () => context.push(AppRoutes.traits(p.id)),
              ),
            // Kinder chatten nicht (weder als Empfänger noch im Kindermodus)
            if (!p.isMe &&
                !p.isChild &&
                !contact &&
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
                child: Column(
                  children: [
                    ProfileHeader(
                      name: p.name,
                      avatarUrl: p.avatarUrl,
                      avatarPreset: p.avatarPreset,
                      bio: p.bio,
                      birthday: p.birthday,
                    ),
                    if (contact)
                      _ContactInfo(overview: p)
                    else if (!p.isChild)
                      ProfileCounts(overview: p),
                    if (!p.isMe && !p.isChild && p.isPublic)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: _FollowButton(overview: p),
                      ),
                  ],
                ),
              ),
            ),
            if (contact)
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    ContactTraitsBanner(profileId: p.id, name: p.name),
                    // Verschenkt: "Wie kam es bei Mama an?"
                    GiftFeedbackCards(profileId: p.id),
                  ],
                ),
              ),
            if (!p.isMe)
              SliverToBoxAdapter(
                child: IdeasForPerson(profileId: p.id, name: p.name),
              ),
            SliverPersistentHeader(
              pinned: true,
              delegate: TabBarHeader(
                TabBar(
                  tabs: contact
                      ? [
                          // Wünsche, die die Pfleger eintragen
                          Tab(
                            key: const Key('tab-contact-wishes'),
                            text: l10n.contactWishesTab,
                          ),
                          Tab(
                            key: const Key('tab-contact-owned'),
                            text: l10n.contactTabOwned(p.name),
                          ),
                        ]
                      : [
                          Tab(text: l10n.wishTabWishes),
                          Tab(text: l10n.wishTabOwned),
                          Tab(text: l10n.wishTabVideos),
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
                isContact: contact,
                birthday: p.birthday,
              ),
              OwnedView(
                profileId: p.id,
                isOwn: p.isMe,
                canAdd: contact,
                ownerName: p.name,
              ),
              if (!contact) CreatorVideosView(profileId: p.id),
            ],
          ),
        ),
      ),
    );
  }
}

class _FollowButton extends ConsumerStatefulWidget {
  const _FollowButton({required this.overview});

  final ProfileOverview overview;

  @override
  ConsumerState<_FollowButton> createState() => _FollowButtonState();
}

class _FollowButtonState extends ConsumerState<_FollowButton> {
  var _busy = false;

  Future<void> _toggle() async {
    final o = widget.overview;
    setState(() => _busy = true);
    try {
      await ref
          .read(wishlistRepositoryProvider)
          .setFollow(o.id, on: !o.isFollowing);
      ref.invalidate(profileOverviewProvider(o.id));
    } catch (e) {
      if (mounted) showFailure(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final following = widget.overview.isFollowing;
    return SizedBox(
      width: 200,
      child: following
          ? OutlinedButton.icon(
              key: const Key('follow'),
              onPressed: _busy ? null : _toggle,
              icon: const Icon(Icons.check),
              label: Text(l10n.followFollowing),
            )
          : FilledButton.icon(
              key: const Key('follow'),
              onPressed: _busy ? null : _toggle,
              icon: const Icon(Icons.add),
              label: Text(l10n.followFollow),
            ),
    );
  }
}

/// Profil ohne App: wer es pflegt und "Mitpflegen einladen". Kein "Für X
/// entdecken" mehr: Likes gibt es nur für sich selbst.
class _ContactInfo extends ConsumerWidget {
  const _ContactInfo({required this.overview});

  final ProfileOverview overview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final p = overview;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
      child: Column(
        children: [
          Chip(
            avatar: const Icon(Icons.person_outline, size: 18),
            label: Text(l10n.contactBadge),
          ),
          if (p.managerNames.isNotEmpty)
            Text(
              l10n.contactManagedBy(p.managerNames.join(', ')),
              key: const Key('contact-managers'),
              style: theme.textTheme.bodySmall,
            ),
          const SizedBox(height: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                child: OutlinedButton.icon(
                  key: const Key('contact-invite'),
                  onPressed: () => _invite(context, ref),
                  icon: const Icon(Icons.person_add_alt),
                  label: Text(l10n.contactInvite),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _invite(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final String link;
    try {
      link = await ref
          .read(profileRepositoryProvider)
          .contactInviteLink(overview.id);
    } catch (e) {
      if (context.mounted) showFailure(context, e);
      return;
    }
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.contactInviteTitle(overview.name),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(l10n.contactInviteBody(overview.name)),
              const SizedBox(height: 16),
              SelectableText(
                link,
                key: const Key('contact-invite-link'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('contact-invite-copy'),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final nav = Navigator.of(context);
                  await Clipboard.setData(ClipboardData(text: link));
                  nav.pop();
                  messenger.showSnackBar(
                    SnackBar(content: Text(l10n.contactInviteCopied)),
                  );
                },
                icon: const Icon(Icons.copy),
                label: Text(l10n.contactInviteCopy),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
