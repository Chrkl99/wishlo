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
import '../../../core/widgets/snack.dart';
import '../data/search_repository.dart';
import '../../gift_group/presentation/start_group_sheet.dart';
import '../domain/search_models.dart';
import 'search_controller.dart';
import 'widgets/gift_feedback.dart';
import 'widgets/search_widgets.dart';

/// Alle eigenen Vormerkungen, nach Person gruppiert. Nur für mich sichtbar.
/// Freie Namen ("Mama") lassen sich mit einem Profil verknüpfen.
class EarmarksScreen extends ConsumerWidget {
  const EarmarksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.earmarksTitle)),
      body: const EarmarksView(),
    );
  }
}

/// Alle Vormerkungen, nach Person gruppiert (eigener Bildschirm oder Tab
/// im eigenen Profil).
class EarmarksView extends ConsumerWidget {
  const EarmarksView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final all = ref.watch(myEarmarksProvider);
    return switch (all) {
      AsyncData(:final value) when value.isEmpty => EmptyState(
        icon: Icons.card_giftcard,
        message: l10n.earmarksEmpty,
      ),
      AsyncData(:final value) => ListView(
        key: const PageStorageKey('earmarks'),
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(l10n.earmarksOnlyYou, style: theme.textTheme.bodySmall),
          ),
          for (final group in _groups(value)) _Group(items: group),
        ],
      ),
      AsyncError(:final error) => EmptyState(
        icon: Icons.wifi_off,
        message: AppFailure.from(error).message(l10n),
        action: FilledButton.tonal(
          onPressed: () => ref.invalidate(myEarmarksProvider),
          child: Text(l10n.actionRetry),
        ),
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }

  static List<List<MyEarmark>> _groups(List<MyEarmark> all) {
    final map = <String, List<MyEarmark>>{};
    for (final e in all) {
      map.putIfAbsent(e.groupKey, () => []).add(e);
    }
    return map.values.toList();
  }
}

class _Group extends ConsumerWidget {
  const _Group({required this.items});

  final List<MyEarmark> items;

  Future<void> _link(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final label = items.first.forName ?? '';
    final person = await pickPerson(
      context,
      title: l10n.earmarksLinkTitle(label),
    );
    if (person == null || !context.mounted) return;
    try {
      final repo = ref.read(searchRepositoryProvider);
      for (final e in items) {
        await repo.linkEarmark(earmarkId: e.id, profileId: person.profileId);
      }
      ref.invalidate(myEarmarksProvider);
      if (context.mounted) {
        showSnack(context, l10n.earmarksLinked(person.name));
      }
    } catch (e) {
      if (context.mounted) showFailure(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final first = items.first;
    final name = first.forName ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          key: Key('earmark-group-${first.groupKey}'),
          leading: ProfileAvatar(
            name: name,
            avatarUrl: first.forAvatarUrl,
            avatarPreset: first.forAvatarPreset,
          ),
          title: Text(name, style: Theme.of(context).textTheme.titleMedium),
          onTap: first.isLabelOnly
              ? null
              : () => context.push(AppRoutes.person(first.forProfileId!)),
          trailing: first.isLabelOnly
              ? TextButton.icon(
                  key: Key('earmark-link-${first.groupKey}'),
                  icon: const Icon(Icons.link),
                  onPressed: () => _link(context, ref),
                  label: Text(l10n.earmarksLink),
                )
              : const Icon(Icons.chevron_right),
        ),
        for (final e in items) EarmarkTile(earmark: e),
        const Divider(),
      ],
    );
  }
}

class EarmarkTile extends ConsumerWidget {
  const EarmarkTile({required this.earmark, super.key});

  final MyEarmark earmark;

  Future<void> _given(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final e = earmark;
    final container = ProviderScope.containerOf(context, listen: false);
    final repo = container.read(searchRepositoryProvider);
    try {
      final id = await repo.markGiven(e.id);
      final open = await repo.feedbackRequests();
      final request = open.where((r) => r.id == id).firstOrNull;
      if (!context.mounted) return;
      // Profil ohne App: ich beantworte es selbst, sonst fragt Wishlo die Person
      if (request != null) {
        await answerGiftFeedback(context, ref, request);
      } else {
        showSnack(context, l10n.ideaGivenAsk(e.forName ?? ''));
      }
    } catch (err) {
      if (context.mounted) showFailure(context, err);
    } finally {
      // Erst jetzt neu laden: die Idee verschwindet aus der Liste
      container
        ..invalidate(myEarmarksProvider)
        ..invalidate(giftFeedbackRequestsProvider)
        ..invalidate(giftFitProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final e = earmark;
    final forId = e.forProfileId;
    final price = e.priceFromCents == null
        ? null
        : l10n.feedPriceFrom(
            formatCentsIn(context, e.priceFromCents!, currency: e.currency),
          );
    return ListTile(
      key: Key('earmark-item-${e.id}'),
      contentPadding: const EdgeInsets.only(left: 32, right: 4),
      leading: ProductThumb(
        imageUrl: e.productImageUrl ?? e.thumbnailUrl,
        size: 44,
      ),
      title: Text(e.productTitle),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ?price == null ? null : Text(price),
          // Abgleich: passt es zu der Person, und warum?
          if (forId != null) IdeaFitLine(productId: e.productId, forId: forId),
        ],
      ),
      isThreeLine: forId != null,
      trailing: forId == null || e.forName == null
          ? null
          : PopupMenuButton<String>(
              key: Key('earmark-menu-${e.id}'),
              onSelected: (v) => switch (v) {
                'given' => _given(context, ref),
                _ => StartGroupSheet.show(
                  context,
                  itemId: 'earmark:${e.id}',
                  giftTitle: e.productTitle,
                  recipientName: e.forName!,
                  recipientProfileId: forId,
                  priceCents: e.priceFromCents,
                ),
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  key: Key('earmark-given-${e.id}'),
                  value: 'given',
                  child: ListTile(
                    leading: const Icon(Icons.check_circle_outline),
                    title: Text(l10n.ideaGiven),
                  ),
                ),
                PopupMenuItem(
                  key: Key('earmark-group-${e.id}'),
                  value: 'group',
                  child: ListTile(
                    leading: const Icon(Icons.groups_outlined),
                    title: Text(l10n.ideaStartGroup),
                  ),
                ),
              ],
            ),
      onTap: () => context.push(AppRoutes.product(e.productId)),
    );
  }
}

/// Kurzer Abgleich unter einer Idee: Urteil und wichtigster Grund.
class IdeaFitLine extends ConsumerWidget {
  const IdeaFitLine({required this.productId, required this.forId, super.key});

  final String productId;
  final String forId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final fit = ref.watch(giftFitProvider(productId, forId)).value;
    if (fit == null) return const SizedBox.shrink();
    final look = fitLook(context, fit);
    final why = [for (final r in fit.reasons) ?fitReasonText(l10n, r)]
        .firstOrNull;
    final style = Theme.of(context).textTheme.bodySmall;
    return Padding(
      key: Key('idea-fit-$productId'),
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(look.icon, size: 14, color: look.color),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              why == null ? look.text : '${look.text} · $why',
              style: style?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Vormerkungen für eine bestimmte Person (in ihrem Profil, nur für mich).
/// Ideen für eine Person, gut sichtbar oben in ihrem Profil. Nur ich sehe sie.
class IdeasForPerson extends ConsumerWidget {
  const IdeasForPerson({
    required this.profileId,
    required this.name,
    super.key,
  });

  final String profileId;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final mine = (ref.watch(myEarmarksProvider).value ?? const <MyEarmark>[])
        .where((e) => e.forProfileId == profileId)
        .toList();
    return Card(
      key: const Key('ideas-for-person'),
      color: scheme.primaryContainer,
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              leading: CircleAvatar(
                backgroundColor: scheme.primary,
                child: Icon(Icons.lightbulb_outline, color: scheme.onPrimary),
              ),
              title: Text(
                l10n.earmarksForPerson(name),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: scheme.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                mine.isEmpty
                    ? l10n.earmarksOnlyYou
                    : '${l10n.ideasCount(mine.length)} · ${l10n.earmarksOnlyYou}',
                style: TextStyle(color: scheme.onPrimaryContainer),
              ),
            ),
            if (mine.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  l10n.ideasEmptyFor(name),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onPrimaryContainer,
                  ),
                ),
              ),
            for (final e in mine) EarmarkTile(earmark: e),
          ],
        ),
      ),
    );
  }
}

/// Person suchen und auswählen (Freunde, öffentliche Profile, eigene Kinder).
Future<PersonHit?> pickPerson(BuildContext context, {required String title}) =>
    showModalBottomSheet<PersonHit>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _PersonPicker(title: title),
    );

class _PersonPicker extends ConsumerStatefulWidget {
  const _PersonPicker({required this.title});

  final String title;

  @override
  ConsumerState<_PersonPicker> createState() => _PersonPickerState();
}

class _PersonPickerState extends ConsumerState<_PersonPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hits = ref.watch(personSearchProvider(_query)).value ?? const [];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                widget.title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
              child: TextField(
                key: const Key('pick-person-search'),
                autofocus: true,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: l10n.earmarkSearchHint,
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 320),
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final h in hits)
                    PersonHitTile(
                      person: h,
                      onTap: () => Navigator.of(context).pop(h),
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
