import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure_message.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../../core/widgets/profile_avatar.dart';
import '../../../../core/widgets/snack.dart';
import '../../../gift_group/presentation/start_group_sheet.dart';
import '../../../profile/presentation/friends_controller.dart';
import '../../../profile/presentation/my_profiles_controller.dart';
import '../../../search/presentation/search_controller.dart';
import '../../../search/presentation/widgets/search_widgets.dart';
import '../../data/feed_repository.dart';
import '../../domain/feed_item.dart';
import '../feed_controller.dart';

/// "Für jemanden vormerken": Person wählen (eigenes Kind, Freund oder per
/// Suche), Einschätzung ansehen, dann vormerken. Oder einen Namen eintippen,
/// wenn die Person nicht in der App ist.
/// Gibt zurück, ob danach (mindestens) eine Vormerkung besteht.
Future<bool?> showEarmarkSheet(
  BuildContext context, {
  required String productId,
  String? videoId,
  String? productTitle,
  int? priceCents,
}) => showModalBottomSheet<bool>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (_) => _EarmarkSheet(
    productId: productId,
    videoId: videoId,
    productTitle: productTitle,
    priceCents: priceCents,
  ),
);

typedef _Person = ({String id, String name, String? url, String? preset});

class _EarmarkSheet extends ConsumerStatefulWidget {
  const _EarmarkSheet({
    required this.productId,
    this.videoId,
    this.productTitle,
    this.priceCents,
  });

  final String productId;
  final String? videoId;
  final String? productTitle;
  final int? priceCents;

  @override
  ConsumerState<_EarmarkSheet> createState() => _EarmarkSheetState();
}

class _EarmarkSheetState extends ConsumerState<_EarmarkSheet> {
  final _label = TextEditingController();
  final _search = TextEditingController();
  String _query = '';
  _Person? _selected;
  bool _busy = false;

  @override
  void dispose() {
    _label.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _add({
    String? profileId,
    String? label,
    required String name,
    bool startGroup = false,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final me = await ref.read(myProfilesControllerProvider.future);
      await ref
          .read(feedRepositoryProvider)
          .addEarmark(
            mainProfileId: me.main.id,
            productId: widget.productId,
            videoId: widget.videoId,
            forProfileId: profileId,
            forLabel: label,
          );
      ref
        ..invalidate(productEarmarksProvider(widget.productId))
        ..invalidate(myEarmarksProvider);
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      final navigator = Navigator.of(context);
      final parent = navigator.context;
      navigator.pop(true);
      if (startGroup && parent.mounted) {
        // Vormerkung + Geschenkgruppe in einem Schritt.
        await StartGroupSheet.show(
          parent,
          itemId: 'earmark:${widget.productId}:$profileId',
          giftTitle: widget.productTitle ?? '',
          recipientName: name,
          recipientProfileId: profileId,
          priceCents: widget.priceCents,
        );
        return;
      }
      if (parent.mounted) showSnack(parent, l10n.earmarkDone(name));
    } catch (e) {
      if (mounted) showFailure(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(Earmark e, int remaining) async {
    try {
      await ref.read(feedRepositoryProvider).removeEarmark(e.id);
      ref
        ..invalidate(productEarmarksProvider(widget.productId))
        ..invalidate(myEarmarksProvider);
      if (remaining == 0 && mounted) Navigator.of(context).pop(false);
    } catch (err) {
      if (mounted) showFailure(context, err);
    }
  }

  void _select(_Person p) => setState(() {
    _selected = p;
    _search.clear();
    _query = '';
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final existing =
        ref.watch(productEarmarksProvider(widget.productId)).value ??
        const <Earmark>[];
    final taken = {for (final e in existing) e.forProfileId};
    final selected = _selected;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.earmarkTitle, style: theme.textTheme.titleMedium),
              Text(l10n.earmarkPrivateHint, style: theme.textTheme.bodySmall),
              const SizedBox(height: 12),
              if (existing.isNotEmpty) ...[
                Text(l10n.earmarkExisting, style: theme.textTheme.labelLarge),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final e in existing)
                      InputChip(
                        key: Key('earmark-${e.id}'),
                        label: Text(e.forName ?? ''),
                        deleteButtonTooltipMessage: l10n.earmarkRemove,
                        onDeleted: () => _remove(e, existing.length - 1),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              if (selected != null)
                ..._confirm(l10n, selected)
              else
                ..._choose(l10n, theme, taken),
            ],
          ),
        ),
      ),
    );
  }

  /// Schritt 2: Einschätzung zur gewählten Person, dann vormerken.
  List<Widget> _confirm(AppLocalizations l10n, _Person p) => [
    Row(
      children: [
        ProfileAvatar(
          name: p.name,
          avatarUrl: p.url,
          avatarPreset: p.preset,
          radius: 18,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(p.name, style: Theme.of(context).textTheme.titleMedium),
        ),
        TextButton(
          key: const Key('earmark-other'),
          onPressed: () => setState(() => _selected = null),
          child: Text(l10n.earmarkOtherPerson),
        ),
      ],
    ),
    const SizedBox(height: 8),
    GiftFitCard(productId: widget.productId, forProfileId: p.id),
    const SizedBox(height: 16),
    FilledButton.icon(
      key: const Key('earmark-confirm'),
      icon: const Icon(Icons.card_giftcard),
      onPressed: _busy ? null : () => _add(profileId: p.id, name: p.name),
      label: Text(l10n.earmarkFor(p.name)),
    ),
    const SizedBox(height: 8),
    OutlinedButton.icon(
      key: const Key('earmark-start-group'),
      icon: const Icon(Icons.groups_outlined),
      onPressed: _busy
          ? null
          : () => _add(profileId: p.id, name: p.name, startGroup: true),
      label: Text(l10n.earmarkStartGroup(p.name)),
    ),
  ];

  /// Schritt 1: Person wählen oder Namen eintippen.
  List<Widget> _choose(
    AppLocalizations l10n,
    ThemeData theme,
    Set<String?> taken,
  ) {
    final me = ref.watch(myProfilesControllerProvider).value;
    final friends = ref.watch(friendsControllerProvider).value?.friends ?? [];
    final people = <_Person>[
      for (final c in [...?me?.contacts, ...?me?.children])
        (id: c.id, name: c.name, url: c.avatarUrl, preset: c.avatarPreset),
      for (final f in friends)
        (
          id: f.profileId,
          name: f.name,
          url: f.avatarUrl,
          preset: f.avatarPreset,
        ),
    ].where((p) => !taken.contains(p.id)).toList();
    final hits = _query.trim().length >= 2
        ? ref.watch(personSearchProvider(_query)).value ?? const []
        : const [];

    return [
      if (people.isNotEmpty)
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final p in people)
              ActionChip(
                key: Key('earmark-friend-${p.id}'),
                avatar: ProfileAvatar(
                  name: p.name,
                  avatarUrl: p.url,
                  avatarPreset: p.preset,
                  radius: 12,
                ),
                label: Text(p.name),
                onPressed: () => _select(p),
              ),
          ],
        ),
      const SizedBox(height: 8),
      TextField(
        key: const Key('earmark-search'),
        controller: _search,
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          hintText: l10n.earmarkSearchHint,
        ),
        onChanged: (v) => setState(() => _query = v),
      ),
      for (final h in hits)
        if (!taken.contains(h.profileId))
          PersonHitTile(
            person: h,
            onTap: () => _select((
              id: h.profileId,
              name: h.name,
              url: h.avatarUrl,
              preset: h.avatarPreset,
            )),
          ),
      const SizedBox(height: 16),
      Text(l10n.earmarkOrName, style: theme.textTheme.bodySmall),
      Row(
        children: [
          Expanded(
            child: TextField(
              key: const Key('earmark-label'),
              controller: _label,
              maxLength: 60,
              decoration: InputDecoration(
                hintText: l10n.earmarkForLabel,
                counterText: '',
              ),
              onSubmitted: (v) => v.trim().isEmpty
                  ? null
                  : _add(label: v.trim(), name: v.trim()),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            key: const Key('earmark-save'),
            onPressed: _busy
                ? null
                : () {
                    final v = _label.text.trim();
                    if (v.isNotEmpty) _add(label: v, name: v);
                  },
            child: Text(l10n.actionEarmark),
          ),
        ],
      ),
    ];
  }
}
