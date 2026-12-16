import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/app_failure_message.dart';
import '../../../core/format/relative_time.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/widgets/empty_state.dart';
import '../domain/gift_group.dart';
import 'gift_group_controller.dart';
import 'new_group_sheet.dart';
import 'widgets/group_widgets.dart';

/// Tab "Gruppen": Hinweise und alle Gruppen, in denen ich mitmache
/// (Eltern auch die Gruppen für ihre Kinder).
class GroupsScreen extends ConsumerWidget {
  const GroupsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final groups = ref.watch(giftGroupsProvider);
    final notices = ref.watch(groupNoticesProvider).value ?? const [];
    final unread = notices.where((n) => !n.read).toList();

    Future<void> refresh() async {
      ref
        ..invalidate(giftGroupsProvider)
        ..invalidate(groupNoticesProvider);
      await ref.read(giftGroupsProvider.future);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.groupsTitle),
        actions: [
          IconButton(
            key: const Key('groups-new'),
            tooltip: l10n.newGroupTitle,
            onPressed: () => showNewGroupSheet(context),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: groups.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off,
          message: AppFailure.from(e).message(l10n),
          action: FilledButton(
            onPressed: refresh,
            child: Text(l10n.actionRetry),
          ),
        ),
        data: (list) {
          final active = list.where((g) => g.status.isActive).toList();
          final done = list.where((g) => !g.status.isActive).toList();
          if (list.isEmpty && unread.isEmpty) {
            return RefreshIndicator(
              onRefresh: refresh,
              child: ListView(
                children: [
                  const SizedBox(height: 80),
                  EmptyState(
                    icon: Icons.groups_outlined,
                    message: l10n.groupsEmpty,
                  ),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                if (unread.isNotEmpty) ...[
                  _SectionTitle(
                    l10n.groupsNotices,
                    action: TextButton(
                      key: const Key('notices-read'),
                      onPressed: () => ref
                          .read(giftGroupActionsProvider.notifier)
                          .markNoticesRead(),
                      child: Text(l10n.groupsNoticesRead),
                    ),
                  ),
                  for (final n in unread.take(5)) _NoticeTile(notice: n),
                  const SizedBox(height: 12),
                ],
                if (active.isNotEmpty) ...[
                  _SectionTitle(l10n.groupsActive),
                  for (final g in active) GroupCard(group: g),
                ],
                if (done.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _SectionTitle(l10n.groupsDone),
                  for (final g in done) GroupCard(group: g),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, {this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
    child: Row(
      children: [
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.titleSmall),
        ),
        ?action,
      ],
    ),
  );
}

class _NoticeTile extends StatelessWidget {
  const _NoticeTile({required this.notice});

  final GroupNotice notice;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final id = notice.groupId;
    return Card(
      child: ListTile(
        key: Key('notice-${notice.id}'),
        leading: const Icon(Icons.notifications_outlined),
        title: Text(groupNoticeText(l10n, notice)),
        subtitle: Text(relativeTime(l10n, notice.createdAt)),
        onTap: id == null ? null : () => context.push(AppRoutes.group(id)),
      ),
    );
  }
}

/// Karte einer Gruppe in der Übersicht.
class GroupCard extends StatelessWidget {
  const GroupCard({required this.group, super.key});

  final GiftGroup group;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final g = group;
    return Card(
      key: Key('group-card-${g.id}'),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(AppRoutes.group(g.id)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  GroupImage(url: g.product?.imageUrl, size: 48),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          groupTitle(l10n, g),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          l10n.groupFor(g.recipient.name),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  GroupStatusChip(status: g.status),
                ],
              ),
              const SizedBox(height: 10),
              GroupProgress(
                collectedCents: g.collectedCents,
                targetCents: g.targetCents,
                currency: g.currency,
                deadline: g.deadline,
                status: g.status,
                dense: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
