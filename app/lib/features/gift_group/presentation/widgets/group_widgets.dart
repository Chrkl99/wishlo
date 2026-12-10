import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/format/money.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../domain/gift_group.dart';

String groupStatusLabel(AppLocalizations l10n, GroupStatus status) =>
    switch (status) {
      GroupStatus.open => l10n.groupStatusOpen,
      GroupStatus.funded => l10n.groupStatusFunded,
      GroupStatus.paidOut => l10n.groupStatusPaidOut,
      GroupStatus.completed => l10n.groupStatusCompleted,
      GroupStatus.refunded => l10n.groupStatusRefunded,
      GroupStatus.cancelled => l10n.groupStatusCancelled,
    };

/// Text eines In-App-Hinweises.
String groupNoticeText(AppLocalizations l10n, GroupNotice n) {
  final title = n.title ?? l10n.noticeUntitled;
  final by = n.by ?? '';
  return switch (n.kind) {
    'group_invite' => l10n.noticeInvite(by, title),
    'group_reminder' => l10n.noticeReminder(title),
    'group_nudge' => l10n.noticeNudge(by, title),
    'group_deadline' => l10n.noticeDeadline(title),
    'group_funded' => l10n.noticeFunded(title),
    'group_organizer' => l10n.noticeOrganizer(title),
    'group_paid_out' => l10n.noticePaidOut(title),
    'group_completed' => l10n.noticeCompleted(title),
    'group_closed' => l10n.noticeClosed(title),
    _ => l10n.noticeGeneric(title),
  };
}

String formatGroupDate(BuildContext context, DateTime d) =>
    DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag())
        .format(d.toLocal());

/// Titel der Gruppe für die Anzeige (eigener Titel, Produkt oder "Geschenk für").
String groupTitle(AppLocalizations l10n, GiftGroup g) =>
    g.displayTitle ?? l10n.groupGiftFor(g.recipient.name);

/// Fortschrittsbalken mit "x von y" und Restzeit.
class GroupProgress extends StatelessWidget {
  const GroupProgress({
    required this.collectedCents,
    required this.targetCents,
    this.currency = 'EUR',
    this.deadline,
    this.status = GroupStatus.open,
    this.dense = false,
    super.key,
  });

  final int collectedCents;
  final int? targetCents;
  final String currency;
  final DateTime? deadline;
  final GroupStatus status;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final target = targetCents;
    final progress = target == null || target <= 0
        ? 0.0
        : (collectedCents / target).clamp(0, 1).toDouble();
    final d = deadline;
    final days = d == null || status != GroupStatus.open
        ? null
        : (d.difference(DateTime.now()).isNegative
              ? 0
              : d.difference(DateTime.now()).inHours ~/ 24);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            key: const Key('group-progress'),
            value: progress,
            minHeight: dense ? 6 : 12,
          ),
        ),
        SizedBox(height: dense ? 4 : 8),
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.groupProgress(
                  formatCentsIn(context, collectedCents, currency: currency),
                  target == null
                      ? '–'
                      : formatCentsIn(context, target, currency: currency),
                ),
                key: const Key('group-progress-text'),
                style: dense
                    ? theme.textTheme.bodySmall
                    : theme.textTheme.titleMedium,
              ),
            ),
            if (days != null)
              Text(l10n.groupDaysLeft(days), style: theme.textTheme.bodySmall),
          ],
        ),
      ],
    );
  }
}

/// Kleine Statusmarke.
class GroupStatusChip extends StatelessWidget {
  const GroupStatusChip({required this.status, super.key});

  final GroupStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (bg, fg) = switch (status) {
      GroupStatus.open => (
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
      ),
      GroupStatus.funded ||
      GroupStatus.paidOut ||
      GroupStatus.completed => (scheme.primary, scheme.onPrimary),
      GroupStatus.refunded || GroupStatus.cancelled => (
        scheme.surfaceContainerHighest,
        scheme.onSurface,
      ),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          groupStatusLabel(AppLocalizations.of(context), status),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: fg),
        ),
      ),
    );
  }
}

/// Bild des Geschenks oder ein Platzhalter.
class GroupImage extends StatelessWidget {
  const GroupImage({this.url, this.size = 56, super.key});

  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: scheme.secondaryContainer,
      child: Icon(
        Icons.card_giftcard,
        color: scheme.onSecondaryContainer,
        size: size / 2,
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox.square(
        dimension: size,
        child: url == null
            ? placeholder
            : Image.network(
                url!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}

/// Bottom Sheet mit Tastatur-Abstand, wie im Rest der App.
Future<T?> showGroupSheet<T>(BuildContext context, Widget child) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(child: child),
      ),
    );

/// Ja/Nein-Abfrage vor folgenreichen Aktionen.
Future<bool> confirmGroupAction(
  BuildContext context, {
  required String message,
  required String confirm,
}) async {
  final l10n = AppLocalizations.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          key: const Key('confirm-ok'),
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return ok ?? false;
}
