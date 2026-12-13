import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/app_failure_message.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/profile_avatar.dart';
import '../../domain/birthday.dart';
import '../../domain/friend.dart';
import '../../domain/person_occasion.dart';
import '../friends_controller.dart';
import '../my_profiles_controller.dart';
import '../occasions_controller.dart';

/// "Für Freunde" → Anlässe: wer als Nächstes Geburtstag oder einen anderen
/// Anlass hat, steht oben.
class OccasionsView extends ConsumerWidget {
  const OccasionsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ref
        .watch(occasionsControllerProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => EmptyState(
            icon: Icons.error_outline,
            message: AppFailure.from(e).message(l10n),
          ),
          data: (all) => ListView(
            key: const PageStorageKey('occasions'),
            padding: const EdgeInsets.fromLTRB(0, 12, 0, 24),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  l10n.occasionsIntro,
                  style: theme.textTheme.bodySmall,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      key: const Key('occasion-add'),
                      onPressed: () => AddOccasionSheet.show(context),
                      icon: const Icon(Icons.add),
                      label: Text(l10n.occasionAdd),
                    ),
                    // Freundesliste: Anfragen, suchen, hinzufügen
                    OutlinedButton.icon(
                      key: const Key('open-friends'),
                      onPressed: () => context.push(AppRoutes.friends),
                      icon: const Icon(Icons.people_outline),
                      label: Text(l10n.occasionsFriendList),
                    ),
                  ],
                ),
              ),
              if (all.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(l10n.occasionsEmpty, textAlign: TextAlign.center),
                ),
              for (final o in all) _OccasionTile(o),
            ],
          ),
        );
  }
}

class _OccasionTile extends ConsumerWidget {
  const _OccasionTile(this.o);

  final PersonOccasion o;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final days = o.daysUntil(DateTime.now());
    final soon = days <= 14;
    final date = DateFormat.MMMMd(locale)
        .format(DateTime(2000, o.date.month, o.date.day));
    return ListTile(
      key: Key('occasion-${o.id}'),
      leading: o.profileId != null
          ? ProfileAvatar(name: o.name, avatarPreset: o.avatarPreset)
          : CircleAvatar(
              backgroundColor: scheme.secondaryContainer,
              child: Icon(
                o.isBirthday || o.title == l10n.occasionBirthday
                    ? Icons.cake_outlined
                    : Icons.celebration_outlined,
                color: scheme.onSecondaryContainer,
              ),
            ),
      title: Text(o.name),
      subtitle: Text(l10n.occasionLine(o.title ?? l10n.occasionBirthday, date)),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: soon ? scheme.primary : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          l10n.occasionInDays(days),
          style: TextStyle(
            color: soon ? scheme.onPrimary : scheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      onTap: o.profileId != null
          ? () => context.push(AppRoutes.person(o.profileId!))
          : o.isCustom
          ? () => _menu(context, ref)
          : null,
      onLongPress: o.isCustom ? () => _menu(context, ref) : null,
    );
  }

  Future<void> _menu(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final remove = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListTile(
          key: const Key('occasion-delete'),
          leading: const Icon(Icons.delete_outline),
          title: Text(l10n.occasionDelete),
          onTap: () => Navigator.of(context).pop(true),
        ),
      ),
    );
    if (remove != true) return;
    try {
      await ref.read(occasionsControllerProvider.notifier).remove(o.id);
    } catch (e) {
      if (context.mounted) showFailure(context, e);
    }
  }
}

/// Eigenen Anlass eintragen: für wen (Freund oder Name), was, wann.
class AddOccasionSheet extends ConsumerStatefulWidget {
  const AddOccasionSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const AddOccasionSheet(),
  );

  @override
  ConsumerState<AddOccasionSheet> createState() => _AddOccasionSheetState();
}

class _AddOccasionSheetState extends ConsumerState<AddOccasionSheet> {
  final _name = TextEditingController();
  final _title = TextEditingController();
  _Person? _friend;
  DateTime? _date;
  var _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _title.dispose();
    super.dispose();
  }

  bool get _valid =>
      _name.text.trim().isNotEmpty &&
      _title.text.trim().isNotEmpty &&
      _date != null;

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year - 100),
      lastDate: DateTime(now.year + 2, 12, 31),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    setState(() => _saving = true);
    try {
      await ref
          .read(occasionsControllerProvider.notifier)
          .add(
            name: _name.text.trim(),
            title: _title.text.trim(),
            date: Birthday(day: _date!.day, month: _date!.month),
            profileId: _friend?.profileId,
          );
      nav.pop();
      messenger.showSnackBar(SnackBar(content: Text(l10n.occasionAdded)));
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showFailure(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final mine = ref.watch(myProfilesControllerProvider).value;
    final friends = <_Person>[
      for (final f
          in ref.watch(friendsControllerProvider).value?.friends ??
              const <FriendSummary>[])
        (profileId: f.profileId, name: f.name, avatarPreset: f.avatarPreset),
      for (final p in [...?mine?.contacts, ...?mine?.children])
        (profileId: p.id, name: p.name, avatarPreset: p.avatarPreset),
    ];
    final presets = [
      l10n.occasionBirthday,
      l10n.occasionPresetWeddingDay,
      l10n.occasionPresetAnniversary,
      l10n.occasionPresetNameDay,
    ];
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.occasionAdd, style: theme.textTheme.titleLarge),
            const SizedBox(height: 16),
            Text(l10n.occasionForLabel, style: theme.textTheme.titleSmall),
            if (friends.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final f in friends)
                    ChoiceChip(
                      key: Key('occasion-friend-${f.profileId}'),
                      avatar: ProfileAvatar(
                        name: f.name,
                        avatarPreset: f.avatarPreset,
                        radius: 10,
                      ),
                      label: Text(f.name),
                      selected: _friend?.profileId == f.profileId,
                      onSelected: (on) => setState(() {
                        _friend = on ? f : null;
                        _name.text = on ? f.name : '';
                      }),
                    ),
                ],
              ),
            TextField(
              key: const Key('occasion-name'),
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(hintText: l10n.occasionForHint),
              onChanged: (_) => setState(() => _friend = null),
            ),
            const SizedBox(height: 16),
            Text(l10n.occasionTitleLabel, style: theme.textTheme.titleSmall),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final p in presets)
                  ChoiceChip(
                    label: Text(p),
                    selected: _title.text == p,
                    onSelected: (_) => setState(() => _title.text = p),
                  ),
              ],
            ),
            TextField(
              key: const Key('occasion-title'),
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(hintText: l10n.occasionTitleHint),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              key: const Key('occasion-date'),
              onPressed: _pickDate,
              icon: const Icon(Icons.event),
              label: Text(
                _date == null
                    ? l10n.occasionPickDate
                    : DateFormat.MMMMd(locale).format(_date!),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                l10n.occasionYearly,
                style: theme.textTheme.bodySmall,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('occasion-save'),
              onPressed: _valid && !_saving ? _save : null,
              child: Text(l10n.occasionSave),
            ),
          ],
        ),
      ),
    );
  }
}

typedef _Person = ({String profileId, String name, String? avatarPreset});
