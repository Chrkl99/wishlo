import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/app_failure_message.dart';
import '../../../core/format/relative_time.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/snack.dart';
import '../data/account_repository.dart';
import '../domain/account.dart';

part 'moderation_screen.g.dart';

@riverpod
Future<List<ModerationNotice>> moderationNotices(Ref ref) =>
    ref.watch(accountRepositoryProvider).moderationNotices();

/// Entscheidungen der Moderation über meine Inhalte – mit Begründung und
/// der Möglichkeit, Widerspruch einzulegen (Digital Services Act).
class ModerationScreen extends ConsumerWidget {
  const ModerationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(moderationNoticesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.moderationTitle)),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off,
          message: AppFailure.from(e).message(l10n),
          action: TextButton(
            onPressed: () => ref.invalidate(moderationNoticesProvider),
            child: Text(l10n.actionRetry),
          ),
        ),
        data: (list) => list.isEmpty
            ? EmptyState(
                icon: Icons.verified_outlined,
                message: l10n.moderationEmpty,
              )
            : RefreshIndicator(
                onRefresh: () => ref.refresh(moderationNoticesProvider.future),
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _NoticeCard(notice: list[i]),
                ),
              ),
      ),
    );
  }
}

class _NoticeCard extends ConsumerWidget {
  const _NoticeCard({required this.notice});

  final ModerationNotice notice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final n = notice;
    final action = switch (n.action) {
      ModerationActionKind.hide => l10n.moderationActionHide,
      ModerationActionKind.delete => l10n.moderationActionDelete,
      ModerationActionKind.ban => l10n.moderationActionBan,
    };
    final target = switch (n.targetType) {
      'video' => l10n.moderationTargetVideo,
      'comment' => l10n.moderationTargetComment,
      'message' => l10n.moderationTargetMessage,
      _ => l10n.moderationTargetProfile,
    };
    final status = switch (n.appealStatus) {
      AppealStatus.open => l10n.moderationAppealOpen,
      AppealStatus.upheld => l10n.moderationAppealUpheld,
      AppealStatus.reverted => l10n.moderationAppealReverted,
      null => n.canAppeal ? null : l10n.moderationAppealExpired,
    };
    return Card(
      key: Key('notice-${n.id}'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$target · $action', style: theme.textTheme.titleSmall),
            Text(
              relativeTime(l10n, n.createdAt),
              style: theme.textTheme.bodySmall,
            ),
            if (n.preview != null && n.preview!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '„${n.preview}“',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(l10n.moderationReason(n.reason)),
            if (status != null) ...[
              const SizedBox(height: 8),
              Text(
                status,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: n.appealStatus == AppealStatus.reverted
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (n.appealNote != null)
              Text(l10n.moderationAppealNote(n.appealNote!)),
            if (n.appealStatus == null && n.canAppeal) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton(
                  key: Key('appeal-${n.id}'),
                  onPressed: () => _appeal(context, ref),
                  child: Text(l10n.moderationAppeal),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _appeal(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final text = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _AppealSheet(),
    );
    if (text == null || !context.mounted) return;
    try {
      await ref.read(accountRepositoryProvider).appeal(notice.id, text);
      ref.invalidate(moderationNoticesProvider);
      if (context.mounted) showSnack(context, l10n.moderationAppealSent);
    } catch (e) {
      if (context.mounted) showFailure(context, e);
    }
  }
}

class _AppealSheet extends StatefulWidget {
  const _AppealSheet();

  @override
  State<_AppealSheet> createState() => _AppealSheetState();
}

class _AppealSheetState extends State<_AppealSheet> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ok = _text.text.trim().length >= 3;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.moderationAppeal,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(l10n.moderationAppealHint),
          const SizedBox(height: 12),
          TextField(
            key: const Key('appeal-text'),
            controller: _text,
            autofocus: true,
            minLines: 3,
            maxLines: 6,
            maxLength: 2000,
            decoration: const InputDecoration(border: OutlineInputBorder()),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          FilledButton(
            key: const Key('appeal-send'),
            onPressed: ok
                ? () => Navigator.pop(context, _text.text.trim())
                : null,
            child: Text(l10n.moderationAppealSend),
          ),
        ],
      ),
    );
  }
}
