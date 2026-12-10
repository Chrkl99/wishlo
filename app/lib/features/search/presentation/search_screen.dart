import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/app_failure_message.dart';
import '../../../core/format/money.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../../chat/presentation/chat_video_screen.dart';
import '../../profile/presentation/friends_controller.dart';
import '../../profile/presentation/my_profiles_controller.dart';
import '../domain/search_models.dart';
import 'search_controller.dart';
import 'widgets/search_widgets.dart';

/// Suche nach Personen, Geschenken und Videos. Im Kindermodus nur Geschenke
/// und Videos (Kinder suchen keine Personen).
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _field = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _set(String q) {
    _field.value = TextEditingValue(
      text: q,
      selection: TextSelection.collapsed(offset: q.length),
    );
    setState(() => _query = q);
  }

  /// Beim Öffnen eines Treffers den Suchbegriff merken.
  void _remember() => ref.read(recentSearchesProvider.notifier).add(_query);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final kid = ref.watch(activeProfileProvider)?.isChild ?? false;
    final tabs = [
      if (!kid)
        Tab(key: const Key('search-tab-people'), text: l10n.searchTabPeople),
      Tab(key: const Key('search-tab-gifts'), text: l10n.searchTabGifts),
      Tab(key: const Key('search-tab-videos'), text: l10n.searchTabVideos),
    ];
    final typing = _query.trim().isNotEmpty;

    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: TextField(
            key: const Key('search-field'),
            controller: _field,
            autofocus: true,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: l10n.searchFieldHint,
              border: InputBorder.none,
              suffixIcon: typing
                  ? IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => _set(''),
                    )
                  : null,
            ),
            onChanged: (v) => setState(() => _query = v),
            onSubmitted: (_) => _remember(),
          ),
          bottom: typing ? TabBar(tabs: tabs) : null,
        ),
        body: !typing
            ? _StartView(onPick: _set)
            : _query.trim().replaceFirst('@', '').length < 2
            ? EmptyState(icon: Icons.search, message: l10n.searchTypeMore)
            : TabBarView(
                children: [
                  if (!kid) _PeopleResults(query: _query, onOpen: _remember),
                  _GiftResults(query: _query, onOpen: _remember),
                  _VideoResults(query: _query, onOpen: _remember),
                ],
              ),
      ),
    );
  }
}

/// Ohne Eingabe: letzte Suchen und Freunde.
class _StartView extends ConsumerWidget {
  const _StartView({required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final recent = ref.watch(recentSearchesProvider);
    final kid = ref.watch(activeProfileProvider)?.isChild ?? false;
    final friends = kid
        ? const []
        : ref.watch(friendsControllerProvider).value?.friends ?? const [];
    if (recent.isEmpty && friends.isEmpty) {
      return EmptyState(icon: Icons.search, message: l10n.searchStart);
    }
    return ListView(
      children: [
        if (recent.isNotEmpty) ...[
          ListTile(
            title: Text(l10n.searchRecent, style: theme.textTheme.titleSmall),
            trailing: TextButton(
              key: const Key('search-clear-recent'),
              onPressed: () =>
                  ref.read(recentSearchesProvider.notifier).clear(),
              child: Text(l10n.searchClearRecent),
            ),
          ),
          for (final q in recent)
            ListTile(
              key: Key('recent-$q'),
              leading: const Icon(Icons.history),
              title: Text(q),
              onTap: () => onPick(q),
            ),
        ],
        if (friends.isNotEmpty) ...[
          ListTile(
            title: Text(l10n.searchFriends, style: theme.textTheme.titleSmall),
          ),
          for (final f in friends)
            ListTile(
              key: Key('search-friend-${f.profileId}'),
              leading: ProfileAvatar(
                name: f.name,
                avatarUrl: f.avatarUrl,
                avatarPreset: f.avatarPreset,
              ),
              title: Text(f.name),
              subtitle: f.handle == null ? null : Text('@${f.handle}'),
              onTap: () => context.push(AppRoutes.person(f.profileId)),
            ),
        ],
      ],
    );
  }
}

Widget _results<T>(
  BuildContext context,
  AsyncValue<List<T>> value, {
  required IconData emptyIcon,
  required String empty,
  required Widget Function(T) item,
}) {
  final l10n = AppLocalizations.of(context);
  return switch (value) {
    AsyncData(:final value) when value.isEmpty => EmptyState(
      icon: emptyIcon,
      message: empty,
    ),
    AsyncData(:final value) => ListView(
      children: [for (final v in value) item(v)],
    ),
    AsyncError(:final error) => EmptyState(
      icon: Icons.wifi_off,
      message: AppFailure.from(error).message(l10n),
    ),
    _ => const Center(child: CircularProgressIndicator()),
  };
}

class _PeopleResults extends ConsumerWidget {
  const _PeopleResults({required this.query, required this.onOpen});

  final String query;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _results(
    context,
    ref.watch(personSearchProvider(query)),
    emptyIcon: Icons.person_search_outlined,
    empty: AppLocalizations.of(context).searchNoPeople,
    item: (PersonHit p) => PersonHitTile(
      person: p,
      onTap: () {
        onOpen();
        context.push(
          p.isChild
              ? AppRoutes.child(p.profileId)
              : AppRoutes.person(p.profileId),
        );
      },
    ),
  );
}

class _GiftResults extends ConsumerWidget {
  const _GiftResults({required this.query, required this.onOpen});

  final String query;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return _results(
      context,
      ref.watch(giftSearchProvider(query)),
      emptyIcon: Icons.card_giftcard,
      empty: l10n.searchNoGifts,
      item: (GiftHit g) => ListTile(
        key: Key('gift-${g.productId}'),
        leading: ProductThumb(
          imageUrl: g.imageUrl ?? g.thumbnailUrl,
          categorySlug: g.categorySlug,
        ),
        title: Text(g.title),
        subtitle: Text(
          [
            ?g.brand,
            if (g.priceFromCents != null)
              l10n.feedPriceFrom(
                formatCentsIn(context, g.priceFromCents!, currency: g.currency),
              ),
            l10n.searchVideoCount(g.videoCount),
          ].join(' · '),
        ),
        onTap: () {
          onOpen();
          context.push(AppRoutes.product(g.productId));
        },
      ),
    );
  }
}

class _VideoResults extends ConsumerWidget {
  const _VideoResults({required this.query, required this.onOpen});

  final String query;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return _results(
      context,
      ref.watch(videoSearchProvider(query)),
      emptyIcon: Icons.smart_display_outlined,
      empty: l10n.searchNoVideos,
      item: (VideoHit v) => ListTile(
        key: Key('video-${v.videoId}'),
        leading: ProductThumb(imageUrl: v.thumbnailUrl),
        title: Text(v.caption ?? v.productTitle ?? ''),
        subtitle: Text(
          [
            if (v.creatorHandle != null) '@${v.creatorHandle}',
            ?v.productTitle,
          ].join(' · '),
        ),
        trailing: v.productId == null
            ? null
            : IconButton(
                tooltip: l10n.searchTabGifts,
                icon: const Icon(Icons.card_giftcard),
                onPressed: () {
                  onOpen();
                  context.push(AppRoutes.product(v.productId!));
                },
              ),
        onTap: () async {
          onOpen();
          try {
            await ChatVideoScreen.openPlayback(context, ref, v.playbackId);
          } catch (e) {
            if (context.mounted) showFailure(context, e);
          }
        },
      ),
    );
  }
}
