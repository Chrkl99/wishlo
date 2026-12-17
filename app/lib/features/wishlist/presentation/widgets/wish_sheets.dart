import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/analytics/analytics.dart';
import '../../../../core/config/env.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/app_failure_message.dart';
import '../../../../core/format/money.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/widgets/snack.dart';
import '../../../gift_group/presentation/gift_group_controller.dart';
import '../../../gift_group/presentation/start_group_sheet.dart';
import '../../../gift_group/presentation/widgets/group_widgets.dart';
import '../../../chat/presentation/share_to_chat_sheet.dart';
import '../../../prices/presentation/offers_sheet.dart';
import '../../../profile/domain/friend.dart';
import '../../../profile/presentation/friends_controller.dart';
import '../../../profile/presentation/my_profiles_controller.dart';
import '../../../profile/domain/birthday.dart';
import '../../../profile/presentation/categories_provider.dart';
import '../../../profile/presentation/widgets/labels.dart';
import '../../../upload/domain/tagging.dart';
import '../../../upload/presentation/upload_labels.dart';
import '../../domain/wish.dart';
import '../wishlist_controller.dart';
import 'wish_card.dart';
import 'wish_source.dart';

Future<T?> _sheet<T>(BuildContext context, Widget child) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: child,
      ),
    );

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  required String confirm,
  Key? confirmKey,
}) async {
  final l10n = AppLocalizations.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          key: confirmKey,
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return ok == true;
}

class _WishHeader extends StatelessWidget {
  const _WishHeader({required this.wish});

  final Wish wish;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox.square(
            dimension: 88,
            child: ProductImage(
              url: wish.imageUrl,
              categorySlug: wish.categorySlug,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(wish.title, style: theme.textTheme.titleMedium),
              if (wish.brand != null) Text(wish.brand!),
              if (wish.priceFromCents != null)
                Text(
                  l10n.feedPriceFrom(
                    formatCentsIn(
                      context,
                      wish.priceFromCents!,
                      currency: wish.currency,
                    ),
                  ),
                  style: theme.textTheme.titleSmall,
                ),
              if (wish.isTopWish)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      Icon(
                        Icons.favorite,
                        size: 16,
                        color: theme.colorScheme.secondary,
                      ),
                      const SizedBox(width: 4),
                      Flexible(child: Text(l10n.wishTopLabel)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Kennzahl „Anteil der Nutzer, die ihr Profil oder eine Kinderliste teilen“.
void trackListShared(WidgetRef ref, String profileId) {
  final main = ref.read(myProfilesControllerProvider).value?.main.id;
  ref.read(analyticsProvider).capture(AnalyticsEvent.listShared, {
    'owner': main == profileId ? 'main' : 'child',
  });
}

/// Teilen mit einem Klick: Link für die Standardliste erzeugen (falls noch
/// keiner gilt) und direkt das Teilen-Menü öffnen.
Future<void> quickShareWishlist(
  BuildContext context,
  WidgetRef ref, {
  required String profileId,
  required String ownerName,
}) async {
  final l10n = AppLocalizations.of(context);
  try {
    final lists = await ref.read(wishlistsProvider(profileId).future);
    final list = lists.where((l) => l.isDefault).firstOrNull ?? lists.first;
    final token = list.isShared(DateTime.now())
        ? list.shareToken!
        : await ref
              .read(wishlistActionsProvider(profileId).notifier)
              .share(list.id);
    final link = shareLink(MediaEnv.shareBaseUrl, token).toString();
    await SharePlus.instance.share(
      ShareParams(
        text: l10n.listShareMessage(ownerName, link),
        subject: l10n.listShareSubject(ownerName),
      ),
    );
    trackListShared(ref, profileId);
  } catch (e) {
    if (context.mounted) showFailure(context, e);
  }
}

/// "Wo am günstigsten?" für einen Wunsch.
class _OffersButton extends StatelessWidget {
  const _OffersButton({required this.wish});

  final Wish wish;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    key: const Key('wish-offers'),
    onPressed: () => OffersSheet.show(
      context,
      productId: wish.productId,
      productTitle: wish.title,
    ),
    icon: const Icon(Icons.storefront_outlined),
    label: Text(AppLocalizations.of(context).wishComparePrices),
  );
}

/// Besucher: Wunsch ansehen, schenken (reservieren), Gruppe starten.
/// Funktioniert für Listen im Profil und für Listen per Teilen-Link.
class WishDetailSheet extends ConsumerWidget {
  const WishDetailSheet._({
    required this.itemId,
    required this.watchWish,
    required this.reserve,
    required this.cancel,
    required this.recipientName,
    this.canReserve = true,
    this.shareToken,
    this.birthday,
  });

  final String itemId;

  /// Für wen der Wunsch ist (Gruppe starten).
  final String recipientName;

  /// Liste per Link geöffnet: der Link berechtigt zum Starten einer Gruppe.
  final String? shareToken;

  /// Für den Fristvorschlag beim Starten einer Gruppe.
  final Birthday? birthday;
  final Wish? Function(WidgetRef ref, String itemId) watchWish;
  final Future<void> Function(WidgetRef ref, String itemId) reserve;
  final Future<void> Function(WidgetRef ref, String itemId) cancel;

  /// false für Eltern auf der Liste ihres Kindes (sie sehen nur, wer schenkt).
  final bool canReserve;

  static Future<void> show(
    BuildContext context, {
    required String listId,
    required WishFilter filter,
    required String itemId,
    required String recipientName,
    Birthday? birthday,
  }) {
    final provider = wishItemsProvider(listId, filter);
    return _sheet(
      context,
      WishDetailSheet._(
        itemId: itemId,
        recipientName: recipientName,
        birthday: birthday,
        watchWish: (ref, id) =>
            ref.watch(provider).value?.where((w) => w.itemId == id).firstOrNull,
        reserve: (ref, id) => ref.read(provider.notifier).reserve(id),
        cancel: (ref, id) => ref.read(provider.notifier).cancel(id),
      ),
    );
  }

  /// Wunsch aus einer Liste, die per Link geöffnet wurde.
  static Future<void> showShared(
    BuildContext context, {
    required String token,
    required String itemId,
    required bool canReserve,
    required String recipientName,
    Birthday? birthday,
  }) {
    final provider = sharedListProvider(token);
    return _sheet(
      context,
      WishDetailSheet._(
        itemId: itemId,
        canReserve: canReserve,
        shareToken: token,
        recipientName: recipientName,
        birthday: birthday,
        watchWish: (ref, id) => ref
            .watch(provider)
            .value
            ?.items
            .where((w) => w.itemId == id)
            .firstOrNull,
        reserve: (ref, id) => ref.read(provider.notifier).reserve(id),
        cancel: (ref, id) => ref.read(provider.notifier).cancel(id),
      ),
    );
  }

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
    String done,
  ) async {
    final l10n = AppLocalizations.of(context);
    try {
      await action();
      if (context.mounted) showSnack(context, done);
    } on ConflictFailure {
      if (context.mounted) showSnack(context, l10n.wishAlreadyReserved);
    } catch (e) {
      if (context.mounted) showFailure(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final wish = watchWish(ref, itemId);
    if (wish == null) return const SizedBox(height: 120);
    final status = wish.status;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _WishHeader(wish: wish),
          if (wish.note != null) ...[
            const SizedBox(height: 12),
            Text(
              wish.note!,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          const SizedBox(height: 20),
          if (status == WishStatus.free && canReserve) ...[
            // Klar machen: reservieren, nicht kaufen
            Text(
              l10n.wishGiveHint,
              key: const Key('wish-give-hint'),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              key: const Key('wish-give'),
              onPressed: () => _run(
                context,
                () => reserve(ref, wish.itemId),
                l10n.wishReservedDone,
              ),
              icon: const Icon(Icons.bookmark_add_outlined),
              label: Text(l10n.wishGive),
            ),
          ] else if (status == WishStatus.reservedByMe) ...[
            Text(
              l10n.wishStatusMine,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              key: const Key('wish-cancel'),
              onPressed: () => _run(
                context,
                () => cancel(ref, wish.itemId),
                l10n.wishReservationCancelled,
              ),
              child: Text(l10n.wishCancelReservation),
            ),
          ] else if (status == WishStatus.reserved)
            Text(
              wishStatusLabel(l10n, wish),
              key: const Key('wish-reserved-info'),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall,
            ),
          if (status == WishStatus.group && wish.group != null)
            _WishGroupInfo(wish: wish)
          else if (status == WishStatus.free ||
              status == WishStatus.reservedByMe) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('wish-start-group'),
              onPressed: () {
                final navigator = Navigator.of(context);
                final parent = navigator.context;
                navigator.pop();
                StartGroupSheet.show(
                  parent,
                  itemId: wish.itemId,
                  giftTitle: wish.title,
                  recipientName: recipientName,
                  priceCents: wish.priceFromCents,
                  shareToken: shareToken,
                  birthDay: birthday?.day,
                  birthMonth: birthday?.month,
                );
              },
              icon: const Icon(Icons.groups_outlined),
              label: Text(l10n.wishStartGroup),
            ),
          ],
          const SizedBox(height: 8),
          _OffersButton(wish: wish),
          if (!(ref.watch(activeProfileProvider)?.isChild ?? false))
            TextButton.icon(
              key: const Key('wish-share-chat'),
              onPressed: () =>
                  ShareToChatSheet.show(context, productId: wish.productId),
              icon: const Icon(Icons.forum_outlined),
              label: Text(l10n.shareToChat),
            ),
        ],
      ),
    );
  }
}

/// Wunsch, für den eine Gruppe sammelt: Fortschritt und mitmachen.
class _WishGroupInfo extends ConsumerStatefulWidget {
  const _WishGroupInfo({required this.wish});

  final Wish wish;

  @override
  ConsumerState<_WishGroupInfo> createState() => _WishGroupInfoState();
}

class _WishGroupInfoState extends ConsumerState<_WishGroupInfo> {
  var _busy = false;

  Future<void> _open() async {
    final group = widget.wish.group!;
    final router = GoRouter.of(context);
    final navigator = Navigator.of(context);
    if (group.isMember) {
      navigator.pop();
      unawaited(router.push(AppRoutes.group(group.id)));
      return;
    }
    setState(() => _busy = true);
    try {
      final id = await ref
          .read(giftGroupActionsProvider.notifier)
          .join(groupId: group.id);
      navigator.pop();
      unawaited(router.push(AppRoutes.group(id)));
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        showFailure(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final group = widget.wish.group!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GroupProgress(
          key: const Key('wish-group-progress'),
          collectedCents: group.collectedCents,
          targetCents: group.targetCents,
          currency: widget.wish.currency,
          dense: true,
        ),
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
          key: const Key('wish-group-open'),
          onPressed: _busy ? null : _open,
          icon: const Icon(Icons.groups),
          label: Text(group.isMember ? l10n.wishGroupOpen : l10n.wishGroupJoin),
        ),
      ],
    );
  }
}

/// Inhaber/Eltern: Priorität, Notiz, Anlass, ausblenden, löschen.
class WishEditSheet extends ConsumerStatefulWidget {
  const WishEditSheet({
    required this.listId,
    required this.wish,
    required this.isDefaultList,
    this.filter = const WishFilter(),
    this.recipientName,
    this.birthday,
    this.sourceOwner,
    super.key,
  });

  final String listId;
  final Wish wish;
  final bool isDefaultList;

  /// Profil ohne App: Name der Person, um die Herkunft zu pflegen.
  final String? sourceOwner;

  /// Name des Kindes: Eltern dürfen für ihr Kind eine Gruppe starten.
  final String? recipientName;
  final Birthday? birthday;

  /// Filter der offenen Liste, damit derselbe (beobachtete) Provider
  /// optimistisch aktualisiert wird.
  final WishFilter filter;

  static Future<void> show(
    BuildContext context, {
    required String listId,
    required Wish wish,
    required bool isDefaultList,
    WishFilter filter = const WishFilter(),
    String? recipientName,
    Birthday? birthday,
    String? sourceOwner,
  }) => _sheet(
    context,
    WishEditSheet(
      listId: listId,
      wish: wish,
      isDefaultList: isDefaultList,
      filter: filter,
      recipientName: recipientName,
      birthday: birthday,
      sourceOwner: sourceOwner,
    ),
  );

  @override
  ConsumerState<WishEditSheet> createState() => _WishEditSheetState();
}

class _WishEditSheetState extends ConsumerState<WishEditSheet> {
  late var _wish = widget.wish;
  late final _note = TextEditingController(text: widget.wish.note);

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  WishItems get _controller =>
      ref.read(wishItemsProvider(widget.listId, widget.filter).notifier);

  Future<void> _save() async {
    final note = _note.text.trim();
    try {
      await _controller.save(_wish.copyWith(note: note.isEmpty ? null : note));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) showFailure(context, e);
    }
  }

  Future<void> _editSource() async {
    final v = await WishSourceSheet.show(
      context,
      ownerName: widget.sourceOwner!,
      initial: _wish.source == null
          ? null
          : WishSourceValue(_wish.source!, _wish.sourceName),
    );
    if (v == null || !mounted) return;
    try {
      await _controller.setSource(_wish.itemId, v.source, name: v.name);
      if (!mounted) return;
      setState(
        () => _wish = _wish.copyWith(source: v.source, sourceName: v.name),
      );
    } catch (e) {
      if (mounted) showFailure(context, e);
    }
  }

  Future<void> _remove() async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirmDialog(
      context,
      title: l10n.wishRemoveTitle,
      body: widget.isDefaultList
          ? l10n.wishRemoveBody
          : l10n.wishRemoveFromListBody,
      confirm: l10n.wishRemove,
      confirmKey: const Key('confirm-remove-wish'),
    );
    if (!ok || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    try {
      await _controller.remove(_wish.itemId);
      messenger.showSnackBar(SnackBar(content: Text(l10n.wishRemoved)));
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(AppFailure.from(e).message(l10n))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _WishHeader(wish: _wish),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _OffersButton(wish: _wish),
          ),
          // Eltern sehen auf Kinderlisten, wer was reserviert hat
          if (_wish.status != null) ...[
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                key: const Key('wish-edit-status'),
                leading: const Icon(Icons.redeem),
                title: Text(wishStatusLabel(l10n, _wish)),
              ),
            ),
            if (_wish.status == WishStatus.group && _wish.group != null)
              _WishGroupInfo(wish: _wish)
            else if ((_wish.status == WishStatus.free ||
                    _wish.status == WishStatus.reservedByMe) &&
                widget.recipientName != null)
              OutlinedButton.icon(
                key: const Key('wish-start-group'),
                onPressed: () {
                  final navigator = Navigator.of(context);
                  final parent = navigator.context;
                  navigator.pop();
                  StartGroupSheet.show(
                    parent,
                    itemId: _wish.itemId,
                    giftTitle: _wish.title,
                    recipientName: widget.recipientName!,
                    priceCents: _wish.priceFromCents,
                    birthDay: widget.birthday?.day,
                    birthMonth: widget.birthday?.month,
                  );
                },
                icon: const Icon(Icons.groups_outlined),
                label: Text(l10n.wishStartGroup),
              ),
          ],
          if (widget.sourceOwner != null) ...[
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                key: const Key('wish-edit-source'),
                leading: const Icon(Icons.chat_bubble_outline),
                title: Text(l10n.wishSourceLabel),
                subtitle: Text(
                  _wish.source == null
                      ? l10n.wishSourceMissing
                      : wishSourceText(l10n, _wish, widget.sourceOwner!)!,
                ),
                trailing: const Icon(Icons.edit_outlined),
                onTap: _editSource,
              ),
            ),
          ],
          const SizedBox(height: 8),
          SwitchListTile(
            key: const Key('wish-priority'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.wishTopLabel),
            secondary: const Icon(Icons.favorite_border),
            value: _wish.isTopWish,
            onChanged: (v) =>
                setState(() => _wish = _wish.copyWith(priority: v ? 2 : 0)),
          ),
          TextField(
            key: const Key('wish-note'),
            controller: _note,
            maxLength: 300,
            decoration: InputDecoration(
              labelText: l10n.wishNoteLabel,
              hintText: l10n.wishNoteHint,
            ),
          ),
          Text(l10n.wishOccasionLabel, style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              ChoiceChip(
                label: Text(l10n.occasionAny),
                selected: _wish.occasion == null,
                onSelected: (_) =>
                    setState(() => _wish = _wish.copyWith(occasion: null)),
              ),
              for (final o in Occasion.values)
                ChoiceChip(
                  key: Key('wish-occasion-${o.dbValue}'),
                  label: Text(occasionLabel(l10n, o)),
                  selected: _wish.occasion == o,
                  onSelected: (_) =>
                      setState(() => _wish = _wish.copyWith(occasion: o)),
                ),
            ],
          ),
          SwitchListTile(
            key: const Key('wish-hidden'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.wishHideLabel),
            subtitle: Text(l10n.wishHideHint),
            secondary: const Icon(Icons.visibility_off_outlined),
            value: _wish.hidden,
            onChanged: (v) => setState(() => _wish = _wish.copyWith(hidden: v)),
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('wish-save'),
            onPressed: _save,
            child: Text(l10n.wishSave),
          ),
          TextButton.icon(
            key: const Key('wish-remove'),
            onPressed: _remove,
            icon: const Icon(Icons.delete_outline),
            label: Text(l10n.wishRemove),
          ),
        ],
      ),
    );
  }
}

/// Filter: Preisspanne, Kategorie, Anlass.
class WishFilterSheet extends ConsumerStatefulWidget {
  const WishFilterSheet({required this.initial, super.key});

  final WishFilter initial;

  static Future<WishFilter?> show(BuildContext context, WishFilter initial) =>
      _sheet<WishFilter>(context, WishFilterSheet(initial: initial));

  @override
  ConsumerState<WishFilterSheet> createState() => _WishFilterSheetState();
}

class _WishFilterSheetState extends ConsumerState<WishFilterSheet> {
  late PriceRange? _price = widget.initial.priceRange;
  late String? _category = widget.initial.categorySlug;
  late Occasion? _occasion = widget.initial.occasion;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final categories = ref.watch(categoriesProvider).value ?? const [];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.wishFilterPrice, style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final r in PriceRange.values)
                ChoiceChip(
                  key: Key('filter-price-${r.dbValue}'),
                  label: Text(priceRangeLabel(l10n, r)),
                  selected: _price == r,
                  onSelected: (on) => setState(() => _price = on ? r : null),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(l10n.wishFilterCategory, style: theme.textTheme.titleSmall),
          DropdownButton<String?>(
            key: const Key('filter-category'),
            isExpanded: true,
            value: _category,
            items: [
              DropdownMenuItem(child: Text(l10n.wishFilterAll)),
              for (final c in categories)
                DropdownMenuItem(value: c, child: Text(categoryLabel(l10n, c))),
            ],
            onChanged: (v) => setState(() => _category = v),
          ),
          const SizedBox(height: 16),
          Text(l10n.wishFilterOccasion, style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final o in Occasion.values)
                ChoiceChip(
                  key: Key('filter-occasion-${o.dbValue}'),
                  label: Text(occasionLabel(l10n, o)),
                  selected: _occasion == o,
                  onSelected: (on) => setState(() => _occasion = on ? o : null),
                ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, const WishFilter()),
                  child: Text(l10n.wishFilterReset),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  key: const Key('filter-apply'),
                  onPressed: () => Navigator.pop(
                    context,
                    WishFilter(
                      priceRange: _price,
                      categorySlug: _category,
                      occasion: _occasion,
                    ),
                  ),
                  child: Text(l10n.wishFilterApply),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Werte einer Liste (Name, Anlass, Budget, Datum, gemeinsam mit).
typedef ListValues = ({
  String title,
  Occasion? occasion,
  int? budgetCents,
  DateTime? eventDate,
  List<ListPartner> partners,
});

class ListEditSheet extends ConsumerStatefulWidget {
  const ListEditSheet({this.initial, this.allowPartners = false, super.key});

  final Wishlist? initial;

  /// Eigenes Profil: Liste mit Partner/Freunden teilen (Hochzeit,
  /// gemeinsamer Geburtstag). Nicht für Kinder und Profile ohne App.
  final bool allowPartners;

  static Future<ListValues?> show(
    BuildContext context, {
    Wishlist? initial,
    bool allowPartners = false,
  }) => _sheet<ListValues>(
    context,
    ListEditSheet(initial: initial, allowPartners: allowPartners),
  );

  @override
  ConsumerState<ListEditSheet> createState() => _ListEditSheetState();
}

class _ListEditSheetState extends ConsumerState<ListEditSheet> {
  late final _title = TextEditingController(text: widget.initial?.title);
  late final _budget = TextEditingController(
    text: widget.initial?.budgetCents == null
        ? ''
        : (widget.initial!.budgetCents! ~/ 100).toString(),
  );
  late Occasion? _occasion = widget.initial?.occasion;
  late DateTime? _date = widget.initial?.eventDate;
  late final _partners = <String, ListPartner>{
    for (final p in widget.initial?.partners ?? const <ListPartner>[])
      p.profileId: p,
  };

  @override
  void dispose() {
    _title.dispose();
    _budget.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5, 12, 31),
    );
    if (d != null) setState(() => _date = d);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final friends = widget.allowPartners
        ? ref.watch(friendsControllerProvider).value?.friends ??
              const <FriendSummary>[]
        : const <FriendSummary>[];
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.initial == null ? l10n.listNew : l10n.listEdit,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Text(l10n.wishOccasionLabel, style: theme.textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final o in Occasion.values)
                ChoiceChip(
                  key: Key('list-occasion-${o.dbValue}'),
                  label: Text(occasionLabel(l10n, o)),
                  selected: _occasion == o,
                  onSelected: (on) => setState(() {
                    _occasion = on ? o : null;
                    // Name vorschlagen, solange keiner eingetragen ist
                    if (on && _title.text.trim().isEmpty) {
                      _title.text = occasionLabel(l10n, o);
                    }
                  }),
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('list-title'),
            controller: _title,
            maxLength: 80,
            decoration: InputDecoration(
              labelText: l10n.listTitleLabel,
              hintText: l10n.listTitleHint,
            ),
            onChanged: (_) => setState(() {}),
          ),
          // Datum des Anlasses: erscheint bei Freunden unter "Anlässe"
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('list-date'),
                  onPressed: _pickDate,
                  icon: const Icon(Icons.event),
                  label: Text(
                    _date == null
                        ? l10n.listDatePick
                        : DateFormat.yMMMMd(locale).format(_date!),
                  ),
                ),
              ),
              if (_date != null)
                IconButton(
                  key: const Key('list-date-clear'),
                  tooltip: l10n.listDateClear,
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => _date = null),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: Text(l10n.listDateHint, style: theme.textTheme.bodySmall),
          ),
          if (friends.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(l10n.listPartnersLabel, style: theme.textTheme.titleSmall),
            Text(l10n.listPartnersHint, style: theme.textTheme.bodySmall),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final f in friends)
                  FilterChip(
                    key: Key('list-partner-${f.profileId}'),
                    label: Text(f.name),
                    selected: _partners.containsKey(f.profileId),
                    onSelected: (on) => setState(
                      () => on
                          ? _partners[f.profileId] = ListPartner(
                              profileId: f.profileId,
                              name: f.name,
                              avatarPreset: f.avatarPreset,
                            )
                          : _partners.remove(f.profileId),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          TextField(
            key: const Key('list-budget'),
            controller: _budget,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(5),
            ],
            decoration: InputDecoration(
              labelText: l10n.listBudgetLabel,
              hintText: l10n.listBudgetHint,
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            key: const Key('list-save'),
            onPressed: _title.text.trim().isEmpty
                ? null
                : () {
                    final euros = int.tryParse(_budget.text);
                    Navigator.pop<ListValues>(context, (
                      title: _title.text.trim(),
                      occasion: _occasion,
                      budgetCents: euros == null ? null : euros * 100,
                      eventDate: _date,
                      partners: _partners.values.toList(),
                    ));
                  },
            child: Text(l10n.listSave),
          ),
        ],
      ),
    );
  }
}

/// Wünsche der Standardliste in eine eigene Liste übernehmen.
class AddWishesSheet extends ConsumerStatefulWidget {
  const AddWishesSheet({
    required this.profileId,
    required this.defaultListId,
    required this.targetListId,
    super.key,
  });

  final String profileId;
  final String defaultListId;
  final String targetListId;

  static Future<void> show(
    BuildContext context, {
    required String profileId,
    required String defaultListId,
    required String targetListId,
  }) => _sheet(
    context,
    AddWishesSheet(
      profileId: profileId,
      defaultListId: defaultListId,
      targetListId: targetListId,
    ),
  );

  @override
  ConsumerState<AddWishesSheet> createState() => _AddWishesSheetState();
}

class _AddWishesSheetState extends ConsumerState<AddWishesSheet> {
  final _picked = <String>{};
  var _busy = false;

  Future<void> _add() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final n = await ref
          .read(wishlistActionsProvider(widget.profileId).notifier)
          .add(widget.targetListId, _picked.toList());
      if (!mounted) return;
      Navigator.pop(context);
      showSnack(context, l10n.listAdded(n));
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        showFailure(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final source = ref
        .watch(wishItemsProvider(widget.defaultListId, const WishFilter()))
        .value;
    final existing = ref
        .watch(wishItemsProvider(widget.targetListId, const WishFilter()))
        .value;
    if (source == null || existing == null) {
      return const SizedBox(
        height: 160,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final have = {for (final w in existing) w.productId};
    final candidates = source
        .where((w) => !have.contains(w.productId))
        .toList();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            l10n.listAddWishesTitle,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        if (candidates.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(l10n.listAddNone),
          )
        else
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final w in candidates)
                  CheckboxListTile(
                    key: Key('add-wish-${w.productId}'),
                    value: _picked.contains(w.productId),
                    onChanged: (v) => setState(
                      () => v == true
                          ? _picked.add(w.productId)
                          : _picked.remove(w.productId),
                    ),
                    secondary: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox.square(
                        dimension: 44,
                        child: ProductImage(
                          url: w.imageUrl,
                          categorySlug: w.categorySlug,
                        ),
                      ),
                    ),
                    title: Text(w.title),
                  ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(24),
          child: FilledButton(
            key: const Key('add-wishes-confirm'),
            onPressed: _picked.isEmpty || _busy ? null : _add,
            child: Text(l10n.listAddConfirm),
          ),
        ),
      ],
    );
  }
}

/// Teilen-Link erstellen, senden, widerrufen.
class ShareListSheet extends ConsumerStatefulWidget {
  const ShareListSheet({
    required this.profileId,
    required this.listId,
    required this.ownerName,
    super.key,
  });

  final String profileId;
  final String listId;
  final String ownerName;

  static Future<void> show(
    BuildContext context, {
    required String profileId,
    required String listId,
    required String ownerName,
  }) => _sheet(
    context,
    ShareListSheet(profileId: profileId, listId: listId, ownerName: ownerName),
  );

  @override
  ConsumerState<ShareListSheet> createState() => _ShareListSheetState();
}

enum _Expiry { none, days30, days90 }

class _ShareListSheetState extends ConsumerState<ShareListSheet> {
  var _expiry = _Expiry.none;
  var _busy = false;

  WishlistActions get _actions =>
      ref.read(wishlistActionsProvider(widget.profileId).notifier);

  Future<void> _guarded(Future<void> Function() f) async {
    setState(() => _busy = true);
    try {
      await f();
    } catch (e) {
      if (mounted) showFailure(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send(String token) async {
    final l10n = AppLocalizations.of(context);
    final link = shareLink(MediaEnv.shareBaseUrl, token).toString();
    await SharePlus.instance.share(
      ShareParams(
        text: l10n.listShareMessage(widget.ownerName, link),
        subject: l10n.listShareSubject(widget.ownerName),
      ),
    );
    trackListShared(ref, widget.profileId);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lists = ref.watch(wishlistsProvider(widget.profileId)).value;
    final list = lists?.where((l) => l.id == widget.listId).firstOrNull;
    if (list == null) return const SizedBox(height: 120);
    final now = DateTime.now();
    final shared = list.isShared(now);
    final token = list.shareToken;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.listShareTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(l10n.listShareHint),
          const SizedBox(height: 16),
          if (shared && token != null) ...[
            Card(
              child: ListTile(
                key: const Key('share-active'),
                leading: const Icon(Icons.link),
                title: Text(
                  list.shareExpiresAt == null
                      ? l10n.listShareActive
                      : l10n.listShareActiveUntil(
                          DateFormat.yMd(
                            Localizations.localeOf(context).toLanguageTag(),
                          ).format(list.shareExpiresAt!.toLocal()),
                        ),
                ),
                subtitle: Text(
                  shareLink(MediaEnv.shareBaseUrl, token).toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('share-send'),
              onPressed: _busy ? null : () => _guarded(() => _send(token)),
              icon: const Icon(Icons.send),
              label: Text(l10n.listShareSend),
            ),
            TextButton(
              key: const Key('share-revoke'),
              onPressed: _busy
                  ? null
                  : () => _guarded(() async {
                      await _actions.revoke(list.id);
                      if (!mounted) return;
                      showSnack(this.context, l10n.listShareRevoked);
                    }),
              child: Text(l10n.listShareRevoke),
            ),
          ] else ...[
            SegmentedButton<_Expiry>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: _Expiry.none,
                  label: Text(l10n.listShareNoExpiry),
                ),
                ButtonSegment(
                  value: _Expiry.days30,
                  label: Text(l10n.listShare30),
                ),
                ButtonSegment(
                  value: _Expiry.days90,
                  label: Text(l10n.listShare90),
                ),
              ],
              selected: {_expiry},
              onSelectionChanged: (s) => setState(() => _expiry = s.first),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('share-create'),
              onPressed: _busy
                  ? null
                  : () => _guarded(() async {
                      final expires = switch (_expiry) {
                        _Expiry.none => null,
                        _Expiry.days30 => now.add(const Duration(days: 30)),
                        _Expiry.days90 => now.add(const Duration(days: 90)),
                      };
                      final t = await _actions.share(
                        list.id,
                        expiresAt: expires,
                      );
                      await _send(t);
                    }),
              icon: const Icon(Icons.add_link),
              label: Text(l10n.listShareCreate),
            ),
          ],
        ],
      ),
    );
  }
}
