import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/generated/app_localizations.dart';
import '../../domain/feed_item.dart';

String reportReasonLabel(AppLocalizations l10n, ReportReason r) => switch (r) {
  ReportReason.misleading => l10n.reportReasonMisleading,
  ReportReason.undisclosedAd => l10n.reportReasonUndisclosedAd,
  ReportReason.spam => l10n.reportReasonSpam,
  ReportReason.offensive => l10n.reportReasonOffensive,
  ReportReason.inappropriate => l10n.reportReasonInappropriate,
  ReportReason.dangerous => l10n.reportReasonDangerous,
  ReportReason.other => l10n.reportReasonOther,
};

/// Fragt den Grund einer Meldung (Kommentar, Nachricht, Profil) ab.
/// `null`, wenn abgebrochen.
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
              for (final r in ReportReason.values.where((r) => !r.videoOnly))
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

/// Meldet ein Video: Grund wählen (auch "Preis/Link/Produkt stimmt nicht" und
/// "Werbung nicht gekennzeichnet"), optional beschreiben, absenden.
/// `null`, wenn abgebrochen.
Future<VideoReport?> askVideoReport(BuildContext context) =>
    showModalBottomSheet<VideoReport>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => const _VideoReportSheet(),
    );

class _VideoReportSheet extends StatefulWidget {
  const _VideoReportSheet();

  @override
  State<_VideoReportSheet> createState() => _VideoReportSheetState();
}

class _VideoReportSheetState extends State<_VideoReportSheet> {
  static const maxDetails = 500;
  ReportReason? _reason;
  final _details = TextEditingController();

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  void _submit() {
    final reason = _reason;
    if (reason == null) return;
    final text = _details.text.trim();
    Navigator.of(context)
        .pop((reason: reason, details: text.isEmpty ? null : text));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final reason = _reason;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Text(
                  l10n.reportTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              RadioGroup<ReportReason>(
                groupValue: reason,
                onChanged: (r) => setState(() => _reason = r),
                child: Column(
                  children: [
                    for (final r in ReportReason.values)
                      RadioListTile<ReportReason>(
                        key: Key('report-${r.name}'),
                        value: r,
                        title: Text(reportReasonLabel(l10n, r)),
                        dense: true,
                      ),
                  ],
                ),
              ),
              if (reason != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                  child: TextField(
                    key: const Key('report-details'),
                    controller: _details,
                    maxLength: maxDetails,
                    minLines: 2,
                    maxLines: 4,
                    decoration: InputDecoration(
                      labelText: reason == ReportReason.other
                          ? l10n.reportDetailsRequired
                          : l10n.reportDetailsOptional,
                      hintText: l10n.reportDetailsHint,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 4),
                child: Text(
                  l10n.reportVideoInfo,
                  style: theme.textTheme.bodySmall,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: FilledButton(
                  key: const Key('report-submit'),
                  onPressed:
                      reason == null ||
                          (reason == ReportReason.other &&
                              _details.text.trim().isEmpty)
                      ? null
                      : _submit,
                  child: Text(l10n.reportSubmit),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
