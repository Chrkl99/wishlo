/// Geschenkgruppe aus Sicht eines Mitglieds (oder der Eltern des beschenkten
/// Kindes). Der Beschenkte bekommt so ein Objekt nie – das sichert das Backend.
library;

enum GroupStatus {
  open,
  funded,
  paidOut,
  completed,
  refunded,
  cancelled;

  static GroupStatus fromDb(String? v) => switch (v) {
    'funded' => funded,
    'paid_out' => paidOut,
    'completed' => completed,
    'refunded' => refunded,
    'cancelled' => cancelled,
    _ => open,
  };

  /// Es wird noch gesammelt oder ausgezahlt.
  bool get isActive => this == open || this == funded;
  bool get isClosed => this == refunded || this == cancelled;
}

enum SplitMode {
  equal,
  custom;

  static SplitMode fromDb(String? v) => v == 'custom' ? custom : equal;
  String get dbValue => name;
}

/// Zahlungsarten im Checkout. Apple Pay und Google Pay laufen über "card".
enum PayMethod {
  card('card'),
  sepaDebit('sepa_debit');

  const PayMethod(this.dbValue);
  final String dbValue;

  static PayMethod? fromDb(String? v) {
    for (final m in values) {
      if (m.dbValue == v) return m;
    }
    return null;
  }
}

enum PayoutAccountStatus {
  none,
  pending,
  verified,
  restricted;

  static PayoutAccountStatus fromDb(String? v) =>
      values.firstWhere((e) => e.name == v, orElse: () => none);
}

class GroupPerson {
  const GroupPerson({
    required this.id,
    required this.name,
    this.isChild = false,
    this.avatarUrl,
    this.avatarPreset,
  });

  final String id;
  final String name;
  final bool isChild;
  final String? avatarUrl;
  final String? avatarPreset;

  factory GroupPerson.fromJson(Map<String, dynamic> j) => GroupPerson(
    id: j['id'] as String? ?? '',
    name: j['name'] as String? ?? '',
    isChild: j['type'] == 'child',
    avatarUrl: j['avatar_url'] as String?,
    avatarPreset: j['avatar_preset'] as String?,
  );
}

class GroupProduct {
  const GroupProduct({
    required this.id,
    required this.title,
    this.brand,
    this.imageUrl,
  });

  final String id;
  final String title;
  final String? brand;
  final String? imageUrl;

  static GroupProduct? fromJson(Object? j) => j is Map<String, dynamic>
      ? GroupProduct(
          id: j['id'] as String? ?? '',
          title: j['title'] as String? ?? '',
          brand: j['brand'] as String?,
          imageUrl: j['image_url'] as String?,
        )
      : null;
}

class GroupMember {
  const GroupMember({
    required this.id,
    required this.name,
    this.profileId,
    this.avatarUrl,
    this.avatarPreset,
    this.isGuest = false,
    this.isMe = false,
    this.isOrganizer = false,
    this.shareCents,
    this.paid = false,
    this.processing = false,
  });

  final String id;
  final String name;

  /// null bei Gästen.
  final String? profileId;
  final String? avatarUrl;
  final String? avatarPreset;
  final bool isGuest;
  final bool isMe;
  final bool isOrganizer;

  /// null = Anteil noch offen (freie Aufteilung).
  final int? shareCents;
  final bool paid;

  /// Lastschrift läuft: Anteil steht fest, Geld kommt noch.
  final bool processing;

  bool get locked => paid || processing;

  factory GroupMember.fromJson(Map<String, dynamic> j) => GroupMember(
    id: j['id'] as String,
    name: j['name'] as String? ?? '',
    profileId: j['profile_id'] as String?,
    avatarUrl: j['avatar_url'] as String?,
    avatarPreset: j['avatar_preset'] as String?,
    isGuest: j['is_guest'] as bool? ?? false,
    isMe: j['is_me'] as bool? ?? false,
    isOrganizer: j['role'] == 'organizer',
    shareCents: j['share_cents'] as int?,
    paid: j['paid'] as bool? ?? false,
    processing: j['processing'] as bool? ?? false,
  );
}

/// Zahlungsart mit der Gebühr für meinen Anteil (getrennt angezeigt).
class MethodFee {
  const MethodFee({required this.method, this.feeCents});

  final PayMethod method;
  final int? feeCents;
}

class GiftGroup {
  const GiftGroup({
    required this.id,
    required this.status,
    required this.recipient,
    required this.collectedCents,
    this.title,
    this.product,
    this.currency = 'EUR',
    this.giftCents,
    this.bufferCents = 0,
    this.payoutFeeCents = 0,
    this.targetCents,
    this.splitMode = SplitMode.equal,
    this.deadline,
    this.closedReason,
    this.organizerName,
    this.membersCount = 1,
    this.isMember = false,
    this.isOrganizer = false,
    this.myMemberId,
    this.myShareCents,
    this.myPaid = false,
    this.myProcessing = false,
    this.myRefundedCents = 0,
    this.inviteToken,
    this.keepBuffer,
    this.hasReceipt = false,
    this.receiptPath,
    this.payoutAccount,
    this.payoutStatus,
    this.methods = const [],
    this.members = const [],
  });

  final String id;
  final String? title;
  final GroupStatus status;
  final GroupPerson recipient;
  final GroupProduct? product;
  final String currency;
  final int? giftCents;
  final int bufferCents;
  final int payoutFeeCents;
  final int? targetCents;
  final int collectedCents;
  final SplitMode splitMode;
  final DateTime? deadline;
  final String? closedReason;
  final String? organizerName;
  final int membersCount;
  final bool isMember;
  final bool isOrganizer;
  final String? myMemberId;
  final int? myShareCents;
  final bool myPaid;
  final bool myProcessing;
  final int myRefundedCents;
  final String? inviteToken;
  final bool? keepBuffer;
  final bool hasReceipt;
  final String? receiptPath;

  /// Nur für den Organisator.
  final PayoutAccountStatus? payoutAccount;

  /// pending | paid | failed (Auszahlung), null = noch keine.
  final String? payoutStatus;
  final List<MethodFee> methods;
  final List<GroupMember> members;

  /// Titel für die Anzeige: eigener Titel, sonst Produkt.
  String? get displayTitle => title ?? product?.title;

  /// Fortschritt 0..1 (kann bei Überschuss 1 sein).
  double get progress {
    final t = targetCents;
    if (t == null || t <= 0) return 0;
    return (collectedCents / t).clamp(0, 1).toDouble();
  }

  int get remainingCents => targetCents == null
      ? 0
      : (targetCents! - collectedCents).clamp(0, targetCents!);

  int get paidCount => members.where((m) => m.paid).length;

  /// Ganze Tage bis zur Frist (0 = heute), null ohne Frist.
  int? daysLeft(DateTime now) {
    final d = deadline;
    if (d == null) return null;
    final diff = d.difference(now);
    if (diff.isNegative) return 0;
    return diff.inHours ~/ 24;
  }

  bool get canPay =>
      isMember &&
      status == GroupStatus.open &&
      !myPaid &&
      !myProcessing &&
      (myShareCents ?? 0) > 0;

  factory GiftGroup.fromJson(Map<String, dynamic> j) {
    final payout = j['payout'];
    return GiftGroup(
      id: j['id'] as String,
      title: j['title'] as String?,
      status: GroupStatus.fromDb(j['status'] as String?),
      recipient: GroupPerson.fromJson(
        (j['recipient'] as Map?)?.cast<String, dynamic>() ?? const {},
      ),
      product: GroupProduct.fromJson(j['product']),
      currency: j['currency'] as String? ?? 'EUR',
      giftCents: j['gift_cents'] as int?,
      bufferCents: j['buffer_cents'] as int? ?? 0,
      payoutFeeCents: j['payout_fee_cents'] as int? ?? 0,
      targetCents: j['target_cents'] as int?,
      collectedCents: j['collected_cents'] as int? ?? 0,
      splitMode: SplitMode.fromDb(j['split_mode'] as String?),
      deadline: j['deadline'] == null
          ? null
          : DateTime.parse(j['deadline'] as String),
      closedReason: j['closed_reason'] as String?,
      organizerName: j['organizer_name'] as String?,
      membersCount: j['members_count'] as int? ?? 1,
      isMember: j['is_member'] as bool? ?? false,
      isOrganizer: j['is_organizer'] as bool? ?? j['role'] == 'organizer',
      myMemberId: j['my_member_id'] as String?,
      myShareCents: j['my_share_cents'] as int?,
      myPaid: j['my_paid'] as bool? ?? false,
      myProcessing: j['my_processing'] as bool? ?? false,
      myRefundedCents: j['my_refunded_cents'] as int? ?? 0,
      inviteToken: j['invite_token'] as String?,
      keepBuffer: j['keep_buffer'] as bool?,
      hasReceipt: j['has_receipt'] as bool? ?? false,
      receiptPath: j['receipt_path'] as String?,
      payoutAccount: j['payout_account'] == null
          ? null
          : PayoutAccountStatus.fromDb(j['payout_account'] as String?),
      payoutStatus: payout is Map ? payout['status'] as String? : null,
      methods: [
        for (final m in (j['methods'] as List? ?? const []))
          if (PayMethod.fromDb((m as Map)['method'] as String?)
              case final method?)
            MethodFee(method: method, feeCents: m['fee_cents'] as int?),
      ],
      members: [
        for (final m in (j['members'] as List? ?? const []))
          GroupMember.fromJson((m as Map).cast<String, dynamic>()),
      ],
    );
  }
}

/// Vorschau des Zielbetrags (vom Backend gerechnet).
class GroupQuote {
  const GroupQuote({
    required this.giftCents,
    required this.bufferCents,
    required this.payoutFeeCents,
    required this.targetCents,
    required this.members,
    required this.perMemberCents,
  });

  final int giftCents;
  final int bufferCents;
  final int payoutFeeCents;
  final int targetCents;
  final int members;
  final int perMemberCents;

  factory GroupQuote.fromJson(Map<String, dynamic> j) => GroupQuote(
    giftCents: j['gift_cents'] as int,
    bufferCents: j['buffer_cents'] as int? ?? 0,
    payoutFeeCents: j['payout_fee_cents'] as int,
    targetCents: j['target_cents'] as int,
    members: j['members'] as int? ?? 1,
    perMemberCents: j['per_member_cents'] as int,
  );
}

/// Eingaben zum Starten einer Gruppe.
class StartGroupInput {
  const StartGroupInput({
    required this.giftCents,
    required this.deadline,
    this.recipientProfileId,
    this.itemId,
    this.shareToken,
    this.title,
    this.bufferCents = 0,
    this.memberProfileIds = const [],
  });

  final String? recipientProfileId;

  /// Freunde, die direkt beim Start mit in die Gruppe kommen.
  final List<String> memberProfileIds;
  final String? itemId;

  /// Kinderliste per Link geöffnet: der Link berechtigt zum Starten.
  final String? shareToken;
  final String? title;
  final int giftCents;
  final int bufferCents;
  final DateTime deadline;
}

/// Einladungslink: was jemand vor dem Beitreten sieht.
class GroupInvite {
  const GroupInvite({
    required this.groupId,
    required this.status,
    required this.recipientName,
    required this.collectedCents,
    this.title,
    this.productTitle,
    this.productImageUrl,
    this.targetCents,
    this.deadline,
    this.organizerName,
    this.membersCount = 1,
    this.isMember = false,
    this.recipientIsChild = false,
  });

  final String groupId;
  final GroupStatus status;
  final String? title;
  final String recipientName;
  final bool recipientIsChild;
  final String? productTitle;
  final String? productImageUrl;
  final int? targetCents;
  final int collectedCents;
  final DateTime? deadline;
  final String? organizerName;
  final int membersCount;
  final bool isMember;

  String? get displayTitle => title ?? productTitle;

  factory GroupInvite.fromJson(Map<String, dynamic> j) {
    final r = (j['recipient'] as Map?) ?? const {};
    final p = j['product'] as Map?;
    return GroupInvite(
      groupId: j['id'] as String,
      status: GroupStatus.fromDb(j['status'] as String?),
      title: j['title'] as String?,
      recipientName: r['name'] as String? ?? '',
      recipientIsChild: r['type'] == 'child',
      productTitle: p?['title'] as String?,
      productImageUrl: p?['image_url'] as String?,
      targetCents: j['target_cents'] as int?,
      collectedCents: j['collected_cents'] as int? ?? 0,
      deadline: j['deadline'] == null
          ? null
          : DateTime.parse(j['deadline'] as String),
      organizerName: j['organizer_name'] as String?,
      membersCount: j['members_count'] as int? ?? 1,
      isMember: j['is_member'] as bool? ?? false,
    );
  }
}

/// In-App-Hinweis (Erinnerung, Einladung, Ziel erreicht …). Push folgt in M8.
class GroupNotice {
  const GroupNotice({
    required this.id,
    required this.kind,
    required this.createdAt,
    this.groupId,
    this.title,
    this.shareCents,
    this.by,
    this.reason,
    this.read = false,
  });

  final String id;
  final String kind;
  final String? groupId;
  final String? title;
  final int? shareCents;
  final String? by;
  final String? reason;
  final DateTime createdAt;
  final bool read;

  factory GroupNotice.fromJson(Map<String, dynamic> j) {
    final data = (j['data'] as Map?) ?? const {};
    return GroupNotice(
      id: j['id'] as String,
      kind: j['kind'] as String,
      groupId: j['group_id'] as String?,
      title: data['title'] as String?,
      shareCents: data['share_cents'] as int?,
      by: data['by'] as String?,
      reason: data['reason'] as String?,
      createdAt: DateTime.parse(j['created_at'] as String),
      read: j['read'] as bool? ?? false,
    );
  }
}

/// Euro-Eingabe ("25", "25,5", "25,50", "1.299,99") in Cent; null wenn ungültig.
int? parseEuroToCents(String input) {
  var s = input
      .trim()
      .replaceAll('€', '')
      .replaceAll(' ', '')
      .replaceAll(' ', '');
  if (s.isEmpty) return null;
  // Tausenderpunkte nur, wenn ein Komma folgt oder Dreiergruppen
  if (s.contains(',')) {
    s = s.replaceAll('.', '').replaceAll(',', '.');
  } else if (RegExp(r'^\d{1,3}(\.\d{3})+$').hasMatch(s)) {
    s = s.replaceAll('.', '');
  }
  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(s)) return null;
  final parts = s.split('.');
  final euros = int.parse(parts[0]);
  final cents = parts.length > 1 ? int.parse(parts[1].padRight(2, '0')) : 0;
  return euros * 100 + cents;
}

/// Vorschlag für die Frist: 5 Tage vor dem nächsten Geburtstag, wenn der in
/// 7–120 Tagen liegt; sonst in 14 Tagen. Immer mittags (keine Zeitzonen-Kante).
DateTime suggestDeadline(DateTime now, {int? birthDay, int? birthMonth}) {
  final today = DateTime(now.year, now.month, now.day);
  if (birthDay != null && birthMonth != null) {
    var next = DateTime(today.year, birthMonth, birthDay);
    if (next.isBefore(today)) {
      next = DateTime(today.year + 1, birthMonth, birthDay);
    }
    final days = next.difference(today).inDays;
    if (days >= 7 && days <= 120) {
      final d = next.subtract(const Duration(days: 5));
      return DateTime(d.year, d.month, d.day, 12);
    }
  }
  final d = today.add(const Duration(days: 14));
  return DateTime(d.year, d.month, d.day, 12);
}
