import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure_message.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../domain/friend.dart';
import 'friends_controller.dart';

/// Freunde, Anfragen (erhalten/gesendet) und Suche.
class FriendsScreen extends ConsumerWidget {
  const FriendsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final incoming =
        ref.watch(friendsControllerProvider).value?.incoming.length ?? 0;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.friendsTitle),
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.friendsTabFriends),
              Tab(
                child: Badge(
                  isLabelVisible: incoming > 0,
                  label: Text('$incoming'),
                  child: Text(l10n.friendsTabRequests),
                ),
              ),
              Tab(text: l10n.friendsTabSearch),
            ],
          ),
        ),
        body: const TabBarView(
          children: [_FriendsTab(), _RequestsTab(), _SearchTab()],
        ),
      ),
    );
  }
}

/// Führt eine Aktion aus und zeigt Fehler an.
Future<void> _act(BuildContext context, Future<void> Function() action) async {
  try {
    await action();
  } catch (e) {
    if (context.mounted) showFailure(context, e);
  }
}

class _FriendsTab extends ConsumerWidget {
  const _FriendsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return ref
        .watch(friendsControllerProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) =>
              EmptyState(icon: Icons.error_outline, message: l10n.errorGeneric),
          data: (overview) {
            if (overview.friends.isEmpty) {
              return EmptyState(
                icon: Icons.people_outline,
                message: l10n.friendsEmpty,
              );
            }
            return ListView(
              children: [
                for (final f in overview.friends)
                  _PersonTile(
                    person: f,
                    trailing: IconButton(
                      tooltip: l10n.friendRemove,
                      icon: const Icon(Icons.person_remove_outlined),
                      onPressed: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            content: Text(l10n.friendRemoveConfirm(f.name)),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: Text(l10n.actionCancel),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: Text(l10n.friendRemove),
                              ),
                            ],
                          ),
                        );
                        if (ok == true && context.mounted) {
                          await _act(
                            context,
                            () => ref
                                .read(friendsControllerProvider.notifier)
                                .remove(f.profileId),
                          );
                        }
                      },
                    ),
                  ),
              ],
            );
          },
        );
  }
}

class _RequestsTab extends ConsumerWidget {
  const _RequestsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final controller = ref.read(friendsControllerProvider.notifier);
    return ref
        .watch(friendsControllerProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) =>
              EmptyState(icon: Icons.error_outline, message: l10n.errorGeneric),
          data: (overview) {
            if (overview.incoming.isEmpty && overview.outgoing.isEmpty) {
              return EmptyState(
                icon: Icons.mark_email_read_outlined,
                message: l10n.requestsEmpty,
              );
            }
            return ListView(
              children: [
                if (overview.incoming.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                    child: Text(
                      l10n.requestsIncoming,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                for (final p in overview.incoming)
                  _PersonTile(
                    person: p,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: () => _act(
                            context,
                            () => controller.decline(p.profileId),
                          ),
                          child: Text(l10n.friendDecline),
                        ),
                        FilledButton(
                          key: Key('accept-${p.profileId}'),
                          onPressed: () => _act(
                            context,
                            () => controller.accept(p.profileId),
                          ),
                          child: Text(l10n.friendAccept),
                        ),
                      ],
                    ),
                  ),
                if (overview.outgoing.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                    child: Text(
                      l10n.requestsOutgoing,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                for (final p in overview.outgoing)
                  _PersonTile(
                    person: p,
                    trailing: TextButton(
                      onPressed: () =>
                          _act(context, () => controller.remove(p.profileId)),
                      child: Text(l10n.friendWithdraw),
                    ),
                  ),
              ],
            );
          },
        );
  }
}

class _SearchTab extends ConsumerStatefulWidget {
  const _SearchTab();

  @override
  ConsumerState<_SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends ConsumerState<_SearchTab> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final results = ref.watch(friendSearchProvider(_query));
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            key: const Key('friend-search'),
            autocorrect: false,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: l10n.searchHint,
            ),
            onChanged: (v) => setState(() => _query = v.trim()),
          ),
        ),
        Expanded(
          child: results.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => EmptyState(
              icon: Icons.error_outline,
              message: l10n.errorGeneric,
            ),
            data: (people) {
              if (_query.replaceFirst('@', '').length < 2) {
                return const SizedBox.shrink();
              }
              if (people.isEmpty) {
                return EmptyState(
                  icon: Icons.search_off,
                  message: l10n.searchNoResults,
                );
              }
              return ListView(
                children: [
                  for (final p in people)
                    _PersonTile(
                      person: p,
                      trailing: _SearchAction(person: p, query: _query),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SearchAction extends ConsumerWidget {
  const _SearchAction({required this.person, required this.query});

  final FriendSummary person;
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(friendsControllerProvider.notifier);
    Future<void> run(Future<void> Function() action) => _act(context, () async {
      await action();
      ref.invalidate(friendSearchProvider(query));
    });

    return switch (person.relation) {
      FriendRelation.friend => Chip(label: Text(l10n.friendIsFriend)),
      FriendRelation.outgoing => OutlinedButton(
        onPressed: () => run(() => controller.remove(person.profileId)),
        child: Text(l10n.friendPending),
      ),
      FriendRelation.incoming => FilledButton(
        onPressed: () => run(() => controller.accept(person.profileId)),
        child: Text(l10n.friendAccept),
      ),
      FriendRelation.none => FilledButton.tonal(
        key: Key('add-${person.profileId}'),
        onPressed: () => run(() => controller.add(person.profileId)),
        child: Text(l10n.friendAdd),
      ),
    };
  }
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({required this.person, required this.trailing});

  final FriendSummary person;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: ProfileAvatar(
        name: person.name,
        avatarUrl: person.avatarUrl,
        avatarPreset: person.avatarPreset,
      ),
      title: Text(person.name),
      subtitle: person.handle == null ? null : Text('@${person.handle}'),
      trailing: trailing,
      onTap: () => context.push(AppRoutes.person(person.profileId)),
    );
  }
}
