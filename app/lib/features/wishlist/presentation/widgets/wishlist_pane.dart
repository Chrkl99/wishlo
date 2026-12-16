import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/app_failure_message.dart';
import '../../../../core/format/money.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/snack.dart';
import '../../../profile/domain/birthday.dart';
import '../../domain/wish.dart';
import '../wishlist_controller.dart';
import 'custom_wish_sheet.dart';
import 'wish_card.dart';
import 'wish_sheets.dart';
import 'wish_source.dart';

/// Listen eines Profils mit Auswahl, Filter und Raster.
/// [isManager]: Inhaber/Eltern bearbeiten, sortieren und teilen;
/// Besucher filtern und schenken.
class WishlistPane extends ConsumerStatefulWidget {
  const WishlistPane({
    required this.profileId,
    required this.ownerName,
    required this.isManager,
    this.isChild = false,
    this.isContact = false,
    this.birthday,
    super.key,
  });

  final String profileId;
  final String ownerName;

  /// Für den Fristvorschlag beim Starten einer Geschenkgruppe.
  final Birthday? birthday;
  final bool isManager;

  /// Profil ohne App (z. B. Mama): von mir gepflegt.
  final bool isContact;
  final bool isChild;

  @override
  ConsumerState<WishlistPane> createState() => _WishlistPaneState();
}

class _WishlistPaneState extends ConsumerState<WishlistPane> {
  String? _listId;
  var _filter = const WishFilter();
  var _sorting = false;

  String _title(AppLocalizations l10n, Wishlist list) =>
      list.title ?? l10n.wishDefaultListTitle;

  WishlistActions get _actions =>
      ref.read(wishlistActionsProvider(widget.profileId).notifier);

  bool get _allowPartners =>
      widget.isManager && !widget.isChild && !widget.isContact;

  /// Neue Liste: anlegen und gleich Wünsche übernehmen.
  Future<void> _newList(Wishlist def) async {
    final values = await ListEditSheet.show(
      context,
      allowPartners: _allowPartners,
    );
    if (values == null || !mounted) return;
    try {
      final id = await _actions.create(
        title: values.title,
        occasion: values.occasion,
        budgetCents: values.budgetCents,
        eventDate: values.eventDate,
        partners: values.partners,
      );
      if (!mounted) return;
      setState(() => _listId = id);
    } catch (e) {
      if (mounted) showFailure(context, e);
    }
  }

  Future<void> _customWish(Wishlist list) async {
    final l10n = AppLocalizations.of(context);
    final v = await CustomWishSheet.show(
      context,
      forName: widget.isContact ? widget.ownerName : null,
    );
    if (v == null || !mounted) return;
    // Profil ohne App: gleich fragen, woher man davon weiß
    final source = widget.isContact
        ? await WishSourceSheet.show(context, ownerName: widget.ownerName)
        : null;
    if (!mounted) return;
    try {
      await _actions.addCustom(
        list.id,
        title: v.title,
        note: v.note,
        priceCents: v.priceCents,
        source: source?.source,
        sourceName: source?.name,
      );
      if (mounted) showSnack(context, l10n.wishCustomAdded);
    } catch (e) {
      if (mounted) showFailure(context, e);
    }
  }

  Future<void> _listMenu(
    _ListAction action,
    Wishlist list,
    Wishlist def,
  ) async {
    final l10n = AppLocalizations.of(context);
    try {
      switch (action) {
        case _ListAction.edit:
          final v = await ListEditSheet.show(
            context,
            initial: list,
            allowPartners: _allowPartners,
          );
          if (v == null) return;
          await _actions.update(
            list.id,
            title: v.title,
            occasion: v.occasion,
            budgetCents: v.budgetCents,
            eventDate: v.eventDate,
            partners: v.partners,
          );
        case _ListAction.add:
          await AddWishesSheet.show(
            context,
            profileId: widget.profileId,
            defaultListId: def.id,
            targetListId: list.id,
          );
        case _ListAction.delete:
          final ok = await confirmDialog(
            context,
            title: l10n.listDeleteTitle,
            body: l10n.listDeleteBody,
            confirm: l10n.listDelete,
            confirmKey: const Key('confirm-delete-list'),
          );
          if (!ok) return;
          await _actions.delete(list.id);
          if (!mounted) return;
          setState(() => _listId = def.id);
          showSnack(context, l10n.listDeleted);
      }
    } catch (e) {
      if (mounted) showFailure(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lists = ref.watch(wishlistsProvider(widget.profileId));
    return lists.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => EmptyState(
        icon: Icons.cloud_off,
        message: AppFailure.from(e).message(l10n),
      ),
      data: (all) {
        if (all.isEmpty) {
          return EmptyState(
            icon: Icons.favorite_border,
            message: l10n.wishEmptyOther(widget.ownerName),
          );
        }
        final def = all.firstWhere((l) => l.isDefault, orElse: () => all.first);
        final list = all.where((l) => l.id == _listId).firstOrNull ?? def;
        return _ListView(
          key: ValueKey('list-${list.id}'),
          pane: widget,
          lists: all,
          list: list,
          defaultList: def,
          filter: _filter,
          sorting: _sorting,
          titleOf: (l) => _title(l10n, l),
          onSelect: (id) => setState(() {
            _listId = id;
            _sorting = false;
          }),
          onNewList: () => _newList(def),
          onCustomWish: () => _customWish(list),
          onFilter: () async {
            final f = await WishFilterSheet.show(context, _filter);
            if (f != null && mounted) setState(() => _filter = f);
          },
          onSort: () => setState(() => _sorting = !_sorting),
          onShare: () => ShareListSheet.show(
            context,
            profileId: widget.profileId,
            listId: list.id,
            ownerName: widget.ownerName,
          ),
          onMenu: (a) => _listMenu(a, list, def),
        );
      },
    );
  }
}

enum _ListAction { edit, add, delete }

class _ListView extends ConsumerWidget {
  const _ListView({
    required this.pane,
    required this.lists,
    required this.list,
    required this.defaultList,
    required this.filter,
    required this.sorting,
    required this.titleOf,
    required this.onSelect,
    required this.onNewList,
    required this.onCustomWish,
    required this.onFilter,
    required this.onSort,
    required this.onShare,
    required this.onMenu,
    super.key,
  });

  final WishlistPane pane;
  final List<Wishlist> lists;
  final Wishlist list;
  final Wishlist defaultList;
  final WishFilter filter;
  final bool sorting;
  final String Function(Wishlist) titleOf;
  final ValueChanged<String> onSelect;
  final VoidCallback onNewList;
  final VoidCallback onCustomWish;
  final VoidCallback onFilter;
  final VoidCallback onSort;
  final VoidCallback onShare;
  final ValueChanged<_ListAction> onMenu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final manager = pane.isManager;
    // Sortieren nur ungefiltert, sonst wären Positionen unklar
    final activeFilter = sorting ? const WishFilter() : filter;
    final provider = wishItemsProvider(list.id, activeFilter);
    final items = ref.watch(provider);

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (lists.length > 1 || manager)
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final l in lists)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: Key('list-chip-${l.id}'),
                      avatar: l.eventDate != null || l.partners.isNotEmpty
                          ? const Icon(Icons.event, size: 18)
                          : null,
                      label: Text('${titleOf(l)} · ${l.itemCount}'),
                      selected: l.id == list.id,
                      onSelected: (_) => onSelect(l.id),
                    ),
                  ),
                if (manager)
                  ActionChip(
                    key: const Key('list-new'),
                    avatar: const Icon(Icons.add, size: 18),
                    label: Text(l10n.listNew),
                    onPressed: onNewList,
                  ),
              ],
            ),
          ),
        if (list.eventDate != null || list.partners.isNotEmpty)
          _ListEventLine(list: list),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
          child: Row(
            children: [
              if (!sorting)
                Flexible(
                  child: TextButton.icon(
                    key: const Key('wish-filter'),
                    onPressed: onFilter,
                    icon: Icon(
                      filter.isEmpty ? Icons.tune : Icons.filter_alt,
                      size: 18,
                    ),
                    label: Text(
                      l10n.wishFilter,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              const Spacer(),
              if (manager) ...[
                // Eigener Wunsch: einfach "+" statt eigenem Reiter
                IconButton.filledTonal(
                  key: const Key('wish-add-custom'),
                  tooltip: l10n.wishAddCustomTooltip,
                  icon: const Icon(Icons.add),
                  onPressed: onCustomWish,
                ),
                IconButton(
                  key: const Key('wish-sort'),
                  tooltip: sorting ? l10n.wishSortDone : l10n.wishSort,
                  isSelected: sorting,
                  icon: const Icon(Icons.swap_vert),
                  selectedIcon: const Icon(Icons.check),
                  onPressed: onSort,
                ),
                IconButton(
                  key: const Key('list-share'),
                  tooltip: l10n.listShare,
                  icon: Icon(
                    list.isShared(DateTime.now())
                        ? Icons.link
                        : Icons.ios_share,
                  ),
                  onPressed: onShare,
                ),
                if (!list.isDefault)
                  PopupMenuButton<_ListAction>(
                    key: const Key('list-menu'),
                    onSelected: onMenu,
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: _ListAction.add,
                        child: Text(l10n.listAddWishes),
                      ),
                      PopupMenuItem(
                        value: _ListAction.edit,
                        child: Text(l10n.listEdit),
                      ),
                      PopupMenuItem(
                        key: const Key('list-menu-delete'),
                        value: _ListAction.delete,
                        child: Text(l10n.listDelete),
                      ),
                    ],
                  ),
              ],
            ],
          ),
        ),
        if (list.budgetCents != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              l10n.wishBudget(formatCentsIn(context, list.budgetCents!)),
              key: const Key('list-budget-info'),
              style: theme.textTheme.titleSmall,
            ),
          ),
        if (manager && pane.isChild)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
            child: Text(l10n.wishParentsHint, style: theme.textTheme.bodySmall),
          ),
        const SizedBox(height: 8),
      ],
    );

    void open(Wish w) => manager
        ? WishEditSheet.show(
            context,
            listId: list.id,
            wish: w,
            isDefaultList: list.isDefault,
            filter: activeFilter,
            recipientName: pane.ownerName,
            birthday: pane.birthday,
            sourceOwner: pane.isContact ? pane.ownerName : null,
          )
        : WishDetailSheet.show(
            context,
            listId: list.id,
            filter: activeFilter,
            itemId: w.itemId,
            recipientName: pane.ownerName,
            birthday: pane.birthday,
          );

    return items.when(
      loading: () => CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: header),
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      ),
      error: (e, _) => CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: header),
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              icon: Icons.cloud_off,
              message: AppFailure.from(e).message(l10n),
            ),
          ),
        ],
      ),
      data: (wishes) => RefreshIndicator(
        onRefresh: () => ref.refresh(provider.future),
        child: CustomScrollView(
          key: const PageStorageKey('wishes'),
          slivers: [
            SliverToBoxAdapter(child: header),
            if (wishes.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.favorite_border,
                  action: filter.isEmpty && manager && !list.isDefault
                      ? OutlinedButton.icon(
                          key: const Key('list-empty-add'),
                          onPressed: () => onMenu(_ListAction.add),
                          icon: const Icon(Icons.playlist_add),
                          label: Text(l10n.listAddWishesTitle),
                        )
                      : null,
                  message: filter.isEmpty && manager && !list.isDefault
                      ? l10n.listEmptyCustom
                      : !filter.isEmpty
                      ? l10n.wishEmptyFiltered
                      : pane.isContact
                      ? l10n.contactLikesEmpty(pane.ownerName)
                      : (manager && !pane.isChild
                            ? l10n.wishEmptyOwn
                            : l10n.wishEmptyOther(pane.ownerName)),
                ),
              )
            else if (sorting)
              SliverReorderableList(
                itemCount: wishes.length,
                onReorderItem: (from, to) async {
                  try {
                    await ref.read(provider.notifier).move(from, to);
                  } catch (e) {
                    if (context.mounted) showFailure(context, e);
                  }
                },
                itemBuilder: (context, i) {
                  final w = wishes[i];
                  return ReorderableDelayedDragStartListener(
                    key: Key('sort-${w.itemId}'),
                    index: i,
                    child: ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox.square(
                          dimension: 44,
                          child: ProductImage(
                            url: w.imageUrl,
                            categorySlug: w.categorySlug,
                          ),
                        ),
                      ),
                      title: Text(w.title, maxLines: 1),
                      trailing: ReorderableDragStartListener(
                        index: i,
                        child: const Icon(Icons.drag_handle),
                      ),
                    ),
                  );
                },
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverGrid.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 220,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.72,
                  ),
                  itemCount: wishes.length,
                  itemBuilder: (context, i) => WishCard(
                    wish: wishes[i],
                    onTap: () => open(wishes[i]),
                    sourceOwner: manager && pane.isContact
                        ? pane.ownerName
                        : null,
                    onSourceTap: () => editWishSource(
                      context,
                      ref.read(
                        wishItemsProvider(list.id, activeFilter).notifier,
                      ),
                      wishes[i],
                      pane.ownerName,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Datum und "gemeinsam mit" einer Anlass-Liste (z. B. Hochzeit).
class _ListEventLine extends StatelessWidget {
  const _ListEventLine({required this.list});

  final Wishlist list;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final date = list.eventDate;
    final parts = <String>[
      if (date != null) ...[
        DateFormat.yMMMMd(locale).format(date),
        l10n.occasionInDays(
          DateTime.utc(date.year, date.month, date.day)
              .difference(
                DateTime.utc(
                  DateTime.now().year,
                  DateTime.now().month,
                  DateTime.now().day,
                ),
              )
              .inDays,
        ),
      ],
      if (list.partners.isNotEmpty)
        l10n.listTogetherWith(list.partners.map((p) => p.name).join(', ')),
    ];
    return Padding(
      key: const Key('list-event-line'),
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
      child: Row(
        children: [
          Icon(
            Icons.celebration_outlined,
            size: 18,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(parts.join(' · '), style: theme.textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
