import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/app_failure_message.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/router/app_routes.dart';
import '../../../feed/presentation/feed_controller.dart';
import '../../../search/domain/search_models.dart';
import '../../../search/presentation/widgets/search_widgets.dart';
import '../wishlist_controller.dart';
import 'wish_card.dart';

Widget _error(AppLocalizations l10n, Object e) => EmptyState(
  icon: Icons.cloud_off,
  message: AppFailure.from(e).message(l10n),
);

const _loading = Center(child: CircularProgressIndicator());

const _grid = SliverGridDelegateWithMaxCrossAxisExtent(
  maxCrossAxisExtent: 200,
  mainAxisSpacing: 12,
  crossAxisSpacing: 12,
  childAspectRatio: 0.8,
);

class _Tile extends StatelessWidget {
  const _Tile({
    required this.title,
    required this.image,
    this.subtitle,
    this.note,
    this.trailing,
    this.onTap,
    super.key,
  });

  final String title;
  final String? subtitle;

  /// Kurzer Satz der Person (bei "Hab ich schon").
  final String? note;
  final Widget image;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  image,
                  if (trailing != null)
                    Positioned(top: 2, right: 2, child: trailing!),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  if (note != null && note!.isNotEmpty)
                    Text(
                      '„$note“',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontStyle: FontStyle.italic,
                      ),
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

/// "Hab ich schon" – damit Schenkende Doppelte vermeiden. Bei Profilen ohne
/// App ([canAdd]) trägt man selbst ein, was die Person schon hat.
class OwnedView extends ConsumerWidget {
  const OwnedView({
    required this.profileId,
    required this.isOwn,
    this.canAdd = false,
    this.ownerName,
    super.key,
  });

  final String profileId;
  final bool isOwn;
  final bool canAdd;
  final String? ownerName;

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final title = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _OwnedEntrySheet(name: ownerName ?? ''),
    );
    if (title == null || !context.mounted) return;
    try {
      await ref
          .read(wishlistActionsProvider(profileId).notifier)
          .addOwned(title);
    } catch (e) {
      if (context.mounted) showFailure(context, e);
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.wishCustomAdded)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final addButton = canAdd
        ? Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ActionChip(
                key: const Key('owned-add'),
                avatar: const Icon(Icons.add, size: 18),
                label: Text(l10n.contactAddOwned),
                onPressed: () => _add(context, ref),
              ),
            ),
          )
        : null;
    return ref
        .watch(ownedProductsProvider(profileId))
        .when(
          loading: () => _loading,
          error: (e, _) => _error(l10n, e),
          data: (items) => CustomScrollView(
            key: const PageStorageKey('owned'),
            slivers: [
              if (addButton != null) SliverToBoxAdapter(child: addButton),
              if (items.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    icon: Icons.inventory_2_outlined,
                    message: isOwn || canAdd
                        ? l10n.ownedEmptyOwn
                        : l10n.ownedEmptyOther,
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverGrid.builder(
                    gridDelegate: _grid,
                    itemCount: items.length,
                    itemBuilder: (_, i) {
                      final o = items[i];
                      final rating = Satisfaction.fromDb(o.satisfaction);
                      final custom = o.productId.startsWith('custom-');
                      return _Tile(
                        key: Key('owned-${o.productId}'),
                        title: o.title,
                        subtitle: [
                          if (rating != null)
                            '${satisfactionEmoji(rating)} '
                                '${satisfactionLabel(l10n, rating)}',
                          ?o.brand,
                        ].join(' · '),
                        note: o.comment,
                        image: ProductImage(
                          url: o.imageUrl,
                          categorySlug: o.categorySlug,
                        ),
                        onTap: custom
                            ? () {}
                            : () =>
                                  context.push(AppRoutes.product(o.productId)),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
  }
}

class _OwnedEntrySheet extends StatefulWidget {
  const _OwnedEntrySheet({required this.name});

  final String name;

  @override
  State<_OwnedEntrySheet> createState() => _OwnedEntrySheetState();
}

class _OwnedEntrySheetState extends State<_OwnedEntrySheet> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = _c.text.trim();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.contactOwnedTitle(widget.name),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('owned-entry'),
            controller: _c,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l10n.contactOwnedName,
              hintText: l10n.contactOwnedHint,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('owned-entry-save'),
            onPressed: text.isEmpty
                ? null
                : () => Navigator.of(context).pop(text),
            child: Text(l10n.contactAddOwned),
          ),
        ],
      ),
    );
  }
}

/// Gespeicherte Videos mit Ordnern – nur für mich sichtbar.
class SavedView extends ConsumerStatefulWidget {
  const SavedView({required this.profileId, super.key});

  final String profileId;

  @override
  ConsumerState<SavedView> createState() => _SavedViewState();
}

class _SavedViewState extends ConsumerState<SavedView> {
  String? _folderId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final folders =
        ref.watch(saveFoldersProvider(widget.profileId)).value ?? const [];
    final provider = savedVideosProvider(widget.profileId);
    return ref
        .watch(provider)
        .when(
          loading: () => _loading,
          error: (e, _) => _error(l10n, e),
          data: (all) {
            if (all.isEmpty) {
              return EmptyState(
                icon: Icons.bookmark_border,
                message: l10n.savedEmpty,
              );
            }
            final shown = _folderId == null
                ? all
                : all.where((v) => v.folderId == _folderId).toList();
            return CustomScrollView(
              key: const PageStorageKey('saved'),
              slivers: [
                if (folders.isNotEmpty)
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 52,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(l10n.savedAll),
                              selected: _folderId == null,
                              onSelected: (_) =>
                                  setState(() => _folderId = null),
                            ),
                          ),
                          for (final f in folders)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                key: Key('saved-folder-${f.id}'),
                                label: Text(f.name),
                                selected: _folderId == f.id,
                                onSelected: (_) =>
                                    setState(() => _folderId = f.id),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverGrid.builder(
                    gridDelegate: _grid,
                    itemCount: shown.length,
                    itemBuilder: (_, i) {
                      final v = shown[i];
                      return _Tile(
                        key: Key('saved-${v.videoId}'),
                        title: v.productTitle,
                        subtitle: v.caption,
                        image: ProductImage(
                          url: v.thumbnailUrl ?? v.productImageUrl,
                          categorySlug: null,
                        ),
                        trailing: IconButton.filledTonal(
                          key: Key('unsave-${v.videoId}'),
                          tooltip: l10n.savedRemove,
                          iconSize: 18,
                          icon: const Icon(Icons.bookmark_remove_outlined),
                          onPressed: () async {
                            try {
                              await ref
                                  .read(provider.notifier)
                                  .remove(v.videoId);
                            } catch (e) {
                              if (context.mounted) showFailure(context, e);
                            }
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
  }
}

/// Live-Videos eines anderen Profils.
class CreatorVideosView extends ConsumerWidget {
  const CreatorVideosView({required this.profileId, super.key});

  final String profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return ref
        .watch(creatorVideosProvider(profileId))
        .when(
          loading: () => _loading,
          error: (e, _) => _error(l10n, e),
          data: (videos) => videos.isEmpty
              ? EmptyState(
                  icon: Icons.videocam_off_outlined,
                  message: l10n.creatorVideosEmpty,
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: _grid,
                  itemCount: videos.length,
                  itemBuilder: (_, i) => _Tile(
                    key: Key('creator-video-${videos[i].id}'),
                    title: videos[i].caption?.isNotEmpty == true
                        ? videos[i].caption!
                        : videos[i].productTitle,
                    subtitle: videos[i].productTitle,
                    image: ProductImage(
                      url: videos[i].thumbnailUrl,
                      categorySlug: null,
                    ),
                  ),
                ),
        );
  }
}
