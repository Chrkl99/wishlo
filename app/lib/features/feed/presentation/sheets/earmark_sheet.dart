import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure_message.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../../core/widgets/profile_avatar.dart';
import '../../../../core/widgets/snack.dart';
import '../../../profile/presentation/friends_controller.dart';
import '../../../profile/presentation/my_profiles_controller.dart';
import '../../data/feed_repository.dart';
import '../../domain/feed_item.dart';
import '../feed_controller.dart';

/// "Für jemanden vormerken": Freund wählen oder Namen eintippen.
/// Gibt zurück, ob danach (mindestens) eine Vormerkung besteht.
Future<bool?> showEarmarkSheet(BuildContext context, FeedItem item) =>
    showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _EarmarkSheet(item: item),
    );

class _EarmarkSheet extends ConsumerStatefulWidget {
  const _EarmarkSheet({required this.item});

  final FeedItem item;

  @override
  ConsumerState<_EarmarkSheet> createState() => _EarmarkSheetState();
}

class _EarmarkSheetState extends ConsumerState<_EarmarkSheet> {
  final _label = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  Future<void> _add({
    String? profileId,
    String? label,
    required String name,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final me = await ref.read(myProfilesControllerProvider.future);
      await ref
          .read(feedRepositoryProvider)
          .addEarmark(
            mainProfileId: me.main.id,
            item: widget.item,
            forProfileId: profileId,
            forLabel: label,
          );
      ref.invalidate(productEarmarksProvider(widget.item.productId));
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      Navigator.of(context).pop(true);
      showSnack(context, l10n.earmarkDone(name));
    } catch (e) {
      if (mounted) showFailure(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(Earmark e, int remaining) async {
    try {
      await ref.read(feedRepositoryProvider).removeEarmark(e.id);
      ref.invalidate(productEarmarksProvider(widget.item.productId));
      if (remaining == 0 && mounted) Navigator.of(context).pop(false);
    } catch (err) {
      if (mounted) showFailure(context, err);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final existing =
        ref.watch(productEarmarksProvider(widget.item.productId)).value ??
        const <Earmark>[];
    final friends = ref.watch(friendsControllerProvider).value?.friends ?? [];
    final taken = {for (final e in existing) e.forProfileId};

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
              if (friends.isNotEmpty)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final f in friends.where(
                      (f) => !taken.contains(f.profileId),
                    ))
                      ActionChip(
                        key: Key('earmark-friend-${f.profileId}'),
                        avatar: ProfileAvatar(
                          name: f.name,
                          avatarUrl: f.avatarUrl,
                          avatarPreset: f.avatarPreset,
                          radius: 12,
                        ),
                        label: Text(f.name),
                        onPressed: _busy
                            ? null
                            : () => _add(profileId: f.profileId, name: f.name),
                      ),
                  ],
                ),
              const SizedBox(height: 12),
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
            ],
          ),
        ),
      ),
    );
  }
}
