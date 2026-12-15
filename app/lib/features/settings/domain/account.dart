/// Gruppe, die das Löschen des Kontos verhindert (ich organisiere sie, Geld liegt darin).
class DeletionBlocker {
  const DeletionBlocker({
    required this.groupId,
    required this.title,
    required this.reason,
    required this.collectedCents,
    required this.currency,
  });

  factory DeletionBlocker.fromJson(Map<String, dynamic> json) =>
      DeletionBlocker(
        groupId: json['group_id'] as String,
        title: json['title'] as String?,
        reason: json['reason'] == 'payout_pending'
            ? BlockReason.payoutPending
            : BlockReason.money,
        collectedCents: (json['collected_cents'] as num?)?.toInt() ?? 0,
        currency: json['currency'] as String? ?? 'EUR',
      );

  final String groupId;
  final String? title;
  final BlockReason reason;
  final int collectedCents;
  final String currency;
}

enum BlockReason { money, payoutPending }

sealed class DeletionResult {
  const DeletionResult();
}

final class AccountDeleted extends DeletionResult {
  const AccountDeleted();
}

final class DeletionBlocked extends DeletionResult {
  const DeletionBlocked(this.blockers);
  final List<DeletionBlocker> blockers;
}

/// Letzte Anmeldung zu lange her: erst erneut anmelden.
final class ReauthRequired extends DeletionResult {
  const ReauthRequired();
}

enum ModerationActionKind { hide, delete, ban }

enum AppealStatus { open, upheld, reverted }

/// Entscheidung der Moderation über einen meiner Inhalte (DSA: Begründung,
/// Widerspruch möglich).
class ModerationNotice {
  const ModerationNotice({
    required this.id,
    required this.targetType,
    required this.action,
    required this.reason,
    required this.preview,
    required this.createdAt,
    required this.canAppeal,
    this.appealText,
    this.appealStatus,
    this.appealNote,
  });

  factory ModerationNotice.fromJson(Map<String, dynamic> json) =>
      ModerationNotice(
        id: json['id'] as String,
        targetType: json['target_type'] as String,
        action: ModerationActionKind.values.byName(json['action'] as String),
        reason: json['reason'] as String,
        preview: json['preview'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
        canAppeal: json['can_appeal'] as bool? ?? false,
        appealText: json['appeal_text'] as String?,
        appealStatus: switch (json['appeal_status']) {
          final String s => AppealStatus.values.byName(s),
          _ => null,
        },
        appealNote: json['appeal_note'] as String?,
      );

  final String id;
  final String targetType;
  final ModerationActionKind action;
  final String reason;
  final String? preview;
  final DateTime createdAt;
  final bool canAppeal;
  final String? appealText;
  final AppealStatus? appealStatus;
  final String? appealNote;
}

/// Stand einer eigenen Meldung (DSA: Eingangsbestätigung, Bearbeitungsstatus,
/// Entscheidung mit Zeitpunkt).
enum ReportState { open, inReview, resolved, rejected }

class MyReport {
  const MyReport({
    required this.id,
    required this.targetType,
    required this.reason,
    required this.state,
    required this.createdAt,
    this.details,
    this.targetText,
    this.handledAt,
  });

  factory MyReport.fromJson(Map<String, dynamic> json) => MyReport(
    id: json['id'] as String,
    targetType: json['target_type'] as String,
    reason: json['reason'] as String,
    details: json['details'] as String?,
    targetText: json['target_text'] as String?,
    state: switch (json['status']) {
      'in_review' => ReportState.inReview,
      'resolved' => ReportState.resolved,
      'rejected' => ReportState.rejected,
      _ => ReportState.open,
    },
    createdAt: DateTime.parse(json['created_at'] as String),
    handledAt: switch (json['handled_at']) {
      final String s => DateTime.parse(s),
      _ => null,
    },
  );

  final String id;
  final String targetType;

  /// Code (z. B. `misleading`) oder bei alten Meldungen Freitext.
  final String reason;
  final String? details;
  final String? targetText;
  final ReportState state;
  final DateTime createdAt;
  final DateTime? handledAt;
}
