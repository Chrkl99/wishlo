import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/app_failure_message.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/snack.dart';
import '../../feed/presentation/feed_controller.dart';
import '../../search/presentation/search_controller.dart';
import '../data/profile_repository.dart';
import '../domain/traits.dart';
import 'my_profiles_controller.dart';
import 'traits_controller.dart';
import 'widgets/trait_labels.dart';

/// Steckbrief ausfüllen: für ein Profil ohne App (Vorschläge in Entdecken)
/// oder freiwillig für das eigene Profil (fließt anonym in Vorschläge ein).
class TraitsScreen extends ConsumerStatefulWidget {
  const TraitsScreen({required this.profileId, super.key});

  final String profileId;

  @override
  ConsumerState<TraitsScreen> createState() => _TraitsScreenState();
}

class _TraitsScreenState extends ConsumerState<TraitsScreen> {
  Set<String>? _selected;
  var _saving = false;

  void _toggle(TraitQuestion q, String answer, bool on) {
    final key = q.key(answer);
    final current = {...?_selected};
    if (!on) {
      current.remove(key);
    } else if (q.maxAnswers == 1) {
      current
        ..removeWhere((k) => k.startsWith('${q.id}:'))
        ..add(key);
    } else {
      final count = current.where((k) => k.startsWith('${q.id}:')).length;
      if (count >= q.maxAnswers) return;
      current.add(key);
    }
    setState(() => _selected = current);
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _saving = true);
    try {
      await ref
          .read(profileRepositoryProvider)
          .saveTraits(widget.profileId, _selected ?? {});
      ref
        ..invalidate(profileTraitsProvider(widget.profileId))
        ..invalidate(giftFitProvider)
        ..invalidate(feedControllerProvider);
      if (!mounted) return;
      showSnack(context, l10n.traitsSaved);
      context.pop();
    } catch (e) {
      if (mounted) showFailure(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final profiles = ref.watch(myProfilesControllerProvider).value;
    final profile = profiles?.byId(widget.profileId);
    final own = profile != null && profile.id == profiles?.main.id;
    final name = profile?.name ?? '';
    final loaded = ref.watch(profileTraitsProvider(widget.profileId));
    if (_selected == null && loaded.hasValue) _selected = {...loaded.value!};
    final selected = _selected ?? const <String>{};

    return Scaffold(
      appBar: AppBar(
        title: Text(own ? l10n.traitsTitleOwn : l10n.traitsTitle(name)),
      ),
      body: switch (loaded) {
        AsyncError(:final error) when _selected == null => EmptyState(
          icon: Icons.error_outline,
          message: AppFailure.from(error).message(l10n),
        ),
        _ when _selected == null => const Center(
          child: CircularProgressIndicator(),
        ),
        _ => ListView(
          key: const Key('traits-form'),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Text(
              own ? l10n.traitsIntroOwn : l10n.traitsIntro(name),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            for (final q in traitQuestions) ...[
              const SizedBox(height: 24),
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.end,
                children: [
                  Text(
                    traitQuestionLabel(l10n, q.id),
                    style: theme.textTheme.titleSmall,
                  ),
                  if (q.maxAnswers > 1) ...[
                    Text(
                      l10n.traitsUpTo(q.maxAnswers),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final a in q.answers)
                    FilterChip(
                      key: Key('trait-${q.key(a)}'),
                      label: Text(traitLabel(l10n, q.key(a))),
                      showCheckmark: false,
                      selected: selected.contains(q.key(a)),
                      onSelected: (on) => _toggle(q, a, on),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 28),
            if (selected.length < minTraits)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  l10n.traitsMinHint(minTraits),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                ),
              ),
            FilledButton(
              key: const Key('traits-save'),
              onPressed: _saving ? null : _save,
              child: Text(l10n.actionSave),
            ),
          ],
        ),
      },
    );
  }
}
