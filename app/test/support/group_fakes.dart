import 'dart:async';
import 'dart:typed_data';

import 'package:wishlo/core/errors/app_failure.dart';
import 'package:wishlo/features/gift_group/data/gift_group_repository.dart';
import 'package:wishlo/features/gift_group/data/receipt_picker.dart';
import 'package:wishlo/features/gift_group/domain/gift_group.dart';
import 'package:wishlo/features/payments/data/payments_repository.dart';
import 'package:wishlo/features/payments/domain/checkout.dart';

const inviteToken = 'invite-token-0123456789abcdef0123456789';

/// Auszahlungskosten wie im Backend (2,00 € + 0,10 € + 0,25 %, aufgerundet),
/// Ziel als Fixpunkt.
({int target, int fee}) targetFor(int base) {
  var target = base;
  for (var i = 0; i < 10; i++) {
    final fee = 210 + (target * 25 + 9999) ~/ 10000;
    final next = base + fee;
    if (next == target) return (target: target, fee: fee);
    target = next;
  }
  return (target: target, fee: target - base);
}

GroupMember member(
  String id,
  String name, {
  int? share,
  bool paid = false,
  bool processing = false,
  bool me = false,
  bool organizer = false,
  bool guest = false,
}) => GroupMember(
  id: id,
  name: name,
  profileId: guest ? null : 'p-$id',
  shareCents: share,
  paid: paid,
  processing: processing,
  isMe: me,
  isOrganizer: organizer,
  isGuest: guest,
);

/// Gruppe für Tests: Anna (ich) organisiert, Carla macht mit.
GiftGroup giftGroup({
  String id = 'g-1',
  GroupStatus status = GroupStatus.open,
  int giftCents = 12000,
  int bufferCents = 0,
  int collected = 0,
  bool organizer = true,
  bool myPaid = false,
  bool myProcessing = false,
  int myRefunded = 0,
  List<GroupMember>? members,
  PayoutAccountStatus? payoutAccount,
  String? payoutStatus,
  bool hasReceipt = false,
  String recipientName = 'David',
  String recipientId = 'p-david',
  String productId = 'prod-1',
  String productTitle = 'Espressomaschine',
  DateTime? deadline,
  String? title = 'Espressomaschine',
}) {
  final t = targetFor(giftCents + bufferCents);
  final ms =
      members ??
      [
        member(
          'm-anna',
          'Anna',
          share: t.target - t.target ~/ 2,
          me: true,
          organizer: organizer,
          paid: myPaid,
          processing: myProcessing,
        ),
        member('m-carla', 'Carla', share: t.target ~/ 2, organizer: !organizer),
      ];
  final mine = ms.where((m) => m.isMe).firstOrNull;
  return GiftGroup(
    id: id,
    title: title,
    status: status,
    recipient: GroupPerson(id: recipientId, name: recipientName),
    product: GroupProduct(id: productId, title: productTitle),
    giftCents: giftCents,
    bufferCents: bufferCents,
    payoutFeeCents: t.fee,
    targetCents: t.target,
    collectedCents: collected,
    deadline: deadline ?? DateTime.now().add(const Duration(days: 10)),
    organizerName: organizer ? 'Anna' : 'Carla',
    membersCount: ms.length,
    isMember: mine != null,
    isOrganizer: organizer,
    myMemberId: mine?.id,
    myShareCents: mine?.shareCents,
    myPaid: mine?.paid ?? false,
    myProcessing: mine?.processing ?? false,
    myRefundedCents: myRefunded,
    inviteToken: inviteToken,
    hasReceipt: hasReceipt,
    receiptPath: hasReceipt ? '$id/beleg.jpg' : null,
    payoutAccount: organizer
        ? (payoutAccount ?? PayoutAccountStatus.none)
        : null,
    payoutStatus: payoutStatus,
    methods: [
      MethodFee(
        method: PayMethod.card,
        feeCents: (mine?.shareCents ?? 0) == 0 ? 0 : 117,
      ),
      const MethodFee(method: PayMethod.sepaDebit, feeCents: 35),
    ],
    members: ms,
  );
}

/// Gruppen im Speicher; Regeln grob wie im Backend.
class FakeGiftGroupRepository implements GiftGroupRepository {
  FakeGiftGroupRepository({
    List<GiftGroup> groups = const [],
    Map<String, GroupInvite>? invites,
    List<GroupNotice>? notices,
  }) : byId = {for (final g in groups) g.id: g},
       invites = {...?invites},
       noticeList = [...?notices];

  final Map<String, GiftGroup> byId;
  final Map<String, GroupInvite> invites;
  final List<GroupNotice> noticeList;
  final started = <StartGroupInput>[];
  final joined = <String>[];
  final calls = <String>[];
  final added = <List<String>>[];
  Map<String, int>? lastShares;
  int nudgeResult = 1;
  Object? failNext;
  final _changes = StreamController<void>.broadcast();

  /// Realtime-Änderung simulieren (z. B. jemand hat gezahlt).
  void emit(GiftGroup updated) {
    byId[updated.id] = updated;
    _changes.add(null);
  }

  void _maybeFail() {
    final f = failNext;
    if (f != null) {
      failNext = null;
      throw f;
    }
  }

  @override
  Future<List<GiftGroup>> groups() async => byId.values.toList();

  @override
  Future<GiftGroup> group(String groupId) async =>
      byId[groupId] ?? (throw const AppFailure.notFound());

  @override
  Future<GroupQuote> quote({
    required int giftCents,
    int bufferCents = 0,
    int members = 1,
  }) async {
    final t = targetFor(giftCents + bufferCents);
    return GroupQuote(
      giftCents: giftCents,
      bufferCents: bufferCents,
      payoutFeeCents: t.fee,
      targetCents: t.target,
      members: members,
      perMemberCents: (t.target / members).ceil(),
    );
  }

  @override
  Future<String> start(StartGroupInput input) async {
    _maybeFail();
    started.add(input);
    final t = targetFor(input.giftCents + input.bufferCents);
    const id = 'g-new';
    byId[id] = giftGroup(
      id: id,
      giftCents: input.giftCents,
      bufferCents: input.bufferCents,
      deadline: input.deadline,
      members: [
        member('m-anna', 'Anna', share: t.target, me: true, organizer: true),
      ],
    );
    return id;
  }

  @override
  Future<GroupInvite?> invite(String token) async => invites[token];

  @override
  Future<String> join({String? groupId, String? inviteToken}) async {
    _maybeFail();
    final id = groupId ?? invites[inviteToken]?.groupId;
    if (id == null) throw const AppFailure.notFound();
    joined.add(id);
    byId.putIfAbsent(id, () => giftGroup(id: id, organizer: false));
    return id;
  }

  @override
  Future<void> leave(String groupId) async {
    calls.add('leave:$groupId');
    byId.remove(groupId);
  }

  @override
  Future<int> addMembers(String groupId, List<String> profileIds) async {
    added.add(profileIds);
    return profileIds.length;
  }

  @override
  Future<void> update(
    String groupId, {
    String? title,
    int? giftCents,
    int? bufferCents,
    DateTime? deadline,
  }) async {
    _maybeFail();
    calls.add('update:$groupId:$giftCents:$bufferCents');
    final g = byId[groupId]!;
    byId[groupId] = giftGroup(
      id: groupId,
      giftCents: giftCents ?? g.giftCents!,
      bufferCents: bufferCents ?? g.bufferCents,
      collected: g.collectedCents,
      deadline: deadline ?? g.deadline,
      status:
          targetFor((giftCents ?? 0) + (bufferCents ?? 0)).target <=
              g.collectedCents
          ? GroupStatus.funded
          : g.status,
      payoutAccount: g.payoutAccount,
    );
  }

  @override
  Future<void> setSplit(
    String groupId,
    SplitMode mode, {
    Map<String, int>? shares,
  }) async {
    _maybeFail();
    calls.add('split:$groupId:${mode.name}');
    lastShares = shares;
  }

  @override
  Future<void> transferOrganizer(String groupId, String memberId) async {
    calls.add('transfer:$groupId:$memberId');
    byId[groupId] = giftGroup(id: groupId, organizer: false);
  }

  @override
  Future<int> nudge(String groupId) async {
    calls.add('nudge:$groupId');
    return nudgeResult;
  }

  @override
  Future<void> cancel(String groupId) async {
    calls.add('cancel:$groupId');
    final g = byId[groupId]!;
    byId[groupId] = giftGroup(
      id: groupId,
      status: GroupStatus.cancelled,
      collected: g.collectedCents,
    );
  }

  @override
  Future<void> uploadReceipt(
    String groupId,
    Uint8List bytes,
    String extension,
  ) async {
    calls.add('receipt:$groupId:$extension:${bytes.length}');
    byId[groupId] = giftGroup(
      id: groupId,
      status: GroupStatus.completed,
      hasReceipt: true,
      payoutStatus: 'paid',
      payoutAccount: PayoutAccountStatus.verified,
    );
  }

  @override
  Future<String> receiptUrl(String path) async =>
      'https://storage.test/receipts/$path?token=x';

  @override
  Future<List<GroupNotice>> notices() async => noticeList;

  @override
  Future<void> markNoticesRead() async {
    calls.add('read');
    noticeList.clear();
  }

  @override
  Stream<void> changes(String groupId) => _changes.stream;
}

class FakePaymentsRepository implements PaymentsRepository {
  final checkouts = <(String, PayMethod)>[];
  final payouts = <(String, bool)>[];
  PayoutOnboarding onboarding = PayoutOnboarding(
    status: PayoutAccountStatus.pending,
    url: Uri.parse('https://connect.stripe.test/onboard'),
  );
  Object? failCheckout;

  @override
  Future<CheckoutSession> checkout(String groupId, PayMethod method) async {
    if (failCheckout != null) throw failCheckout!;
    checkouts.add((groupId, method));
    return CheckoutSession(
      url: Uri.parse('https://checkout.stripe.test/cs_$groupId'),
      amountCents: 6000,
      feeCents: 117,
      totalCents: 6117,
    );
  }

  @override
  Future<PayoutOnboarding> connectPayoutAccount() async => onboarding;

  @override
  Future<void> payout(String groupId, {required bool keepBuffer}) async {
    payouts.add((groupId, keepBuffer));
  }
}

class FakeReceiptPicker implements ReceiptPicker {
  PickedReceipt? next = PickedReceipt(Uint8List.fromList([1, 2, 3]), 'jpg');
  final requests = <bool>[];

  @override
  Future<PickedReceipt?> pick({required bool camera}) async {
    requests.add(camera);
    return next;
  }
}
