import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/app_failure_message.dart';
import '../../../core/format/relative_time.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/widgets/empty_state.dart';
import '../../feed/domain/feed_item.dart';
import '../../feed/presentation/sheets/report_sheet.dart';
import '../data/account_repository.dart';
import '../domain/account.dart';

part 'my_reports_screen.g.dart';

@riverpod
Future<List<MyReport>> myReports(Ref ref) =>
    ref.watch(accountRepositoryProvider).myReports();

/// Meine Meldungen: Eingang, Bearbeitungsstand und Entscheidung
/// (Digital Services Act, Art. 16).
class MyReportsScreen extends ConsumerWidget {
  const MyReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(myReportsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.myReportsTitle)),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off,
          message: AppFailure.from(e).message(l10n),
          action: TextButton(
            onPressed: () => ref.invalidate(myReportsProvider),
            child: Text(l10n.actionRetry),
          ),
        ),
        data: (list) => list.isEmpty
            ? EmptyState(
                icon: Icons.flag_outlined,
                message: l10n.myReportsEmpty,
              )
            : RefreshIndicator(
                onRefresh: () => ref.refresh(myReportsProvider.future),
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _ReportCard(report: list[i]),
                ),
              ),
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report});

  final MyReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final r = report;
    final target = switch (r.targetType) {
      'video' => l10n.moderationTargetVideo,
      'comment' => l10n.moderationTargetComment,
      'message' => l10n.moderationTargetMessage,
      _ => l10n.moderationTargetProfile,
    };
    final known = ReportReason.values
        .where((x) => x.dbValue == r.reason)
        .firstOrNull;
    final reason = known == null ? r.reason : reportReasonLabel(l10n, known);
    final (state, color) = switch (r.state) {
      ReportState.open => (l10n.myReportsOpen, theme.colorScheme.secondary),
      ReportState.inReview => (
        l10n.myReportsInReview,
        theme.colorScheme.tertiary,
      ),
      ReportState.resolved => (
        l10n.myReportsResolved,
        theme.colorScheme.primary,
      ),
      ReportState.rejected => (
        l10n.myReportsRejected,
        theme.colorScheme.onSurfaceVariant,
      ),
    };
    return Card(
      key: Key('my-report-${r.id}'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$target · $reason', style: theme.textTheme.titleSmall),
            if (r.targetText != null && r.targetText!.isNotEmpty)
              Text(
                '„${r.targetText}“',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontStyle: FontStyle.italic,
                ),
              ),
            if (r.details != null && r.details!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(l10n.myReportsDetails(r.details!)),
            ],
            const SizedBox(height: 8),
            Text(
              state,
              key: Key('my-report-state-${r.id}'),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              l10n.myReportsReceived(relativeTime(l10n, r.createdAt)),
              style: theme.textTheme.bodySmall,
            ),
            if (r.handledAt != null)
              Text(
                l10n.myReportsDecided(relativeTime(l10n, r.handledAt!)),
                style: theme.textTheme.bodySmall,
              ),
          ],
        ),
      ),
    );
  }
}
