import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/generated/app_localizations.dart';
import '../../domain/feed_item.dart';

String reportReasonLabel(AppLocalizations l10n, ReportReason r) => switch (r) {
  ReportReason.spam => l10n.reportReasonSpam,
  ReportReason.offensive => l10n.reportReasonOffensive,
  ReportReason.inappropriate => l10n.reportReasonInappropriate,
  ReportReason.dangerous => l10n.reportReasonDangerous,
  ReportReason.other => l10n.reportReasonOther,
};

/// Fragt den Grund einer Meldung ab. `null`, wenn abgebrochen.
Future<ReportReason?> askReportReason(BuildContext context) =>
    showModalBottomSheet<ReportReason>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Text(
                  l10n.reportTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              for (final r in ReportReason.values)
                ListTile(
                  key: Key('report-${r.name}'),
                  title: Text(reportReasonLabel(l10n, r)),
                  onTap: () => Navigator.of(context).pop(r),
                ),
            ],
          ),
        );
      },
    );
