import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/analytics/analytics.dart';
import '../../../core/errors/app_failure.dart';
import '../../payments/data/payments_repository.dart';
import '../../payments/domain/checkout.dart';
import '../../prices/data/prices_repository.dart';
import '../data/gift_group_repository.dart';
import '../data/receipt_picker.dart';
import '../domain/gift_group.dart';

part 'gift_group_controller.g.dart';

@riverpod
Future<List<GiftGroup>> giftGroups(Ref ref) =>
    ref.watch(giftGroupRepositoryProvider).groups();

@riverpod
Future<List<GroupNotice>> groupNotices(Ref ref) =>
    ref.watch(giftGroupRepositoryProvider).notices();

/// Zählt Realtime-Änderungen an Topf/Zahlungen einer Gruppe.
@riverpod
Stream<int> groupChanges(Ref ref, String groupId) async* {
  var n = 0;
  await for (final _
      in ref.watch(giftGroupRepositoryProvider).changes(groupId)) {
    yield ++n;
  }
}

/// Details einer Gruppe; lädt bei jeder Realtime-Änderung neu (Fortschritt live).
@riverpod
Future<GiftGroup> giftGroup(Ref ref, String groupId) {
  ref.watch(groupChangesProvider(groupId));
  return ref.watch(giftGroupRepositoryProvider).group(groupId);
}

@riverpod
Future<GroupInvite?> groupInvite(Ref ref, String token) =>
    ref.watch(giftGroupRepositoryProvider).invite(token);

@riverpod
Future<GroupQuote> groupQuote(
  Ref ref,
  int giftCents,
  int bufferCents, {
  int members = 1,
}) => ref
    .watch(giftGroupRepositoryProvider)
    .quote(giftCents: giftCents, bufferCents: bufferCents, members: members);

/// Alle Aktionen rund um Gruppen und Geld. keepAlive, damit ein Aufruf nicht
/// abbricht, wenn der Bildschirm dabei geschlossen wird.
@Riverpod(keepAlive: true)
class GiftGroupActions extends _$GiftGroupActions {
  @override
  void build() {}

  GiftGroupRepository get _repo => ref.read(giftGroupRepositoryProvider);
  PaymentsRepository get _payments => ref.read(paymentsRepositoryProvider);

  void _refresh([String? groupId]) {
    ref.invalidate(giftGroupsProvider);
    if (groupId != null) ref.invalidate(giftGroupProvider(groupId));
  }

  Future<String> start(StartGroupInput input) async {
    final id = await _repo.start(input);
    if (input.memberProfileIds.isNotEmpty) {
      await _repo.addMembers(id, input.memberProfileIds);
    }
    ref.read(analyticsProvider).capture(AnalyticsEvent.groupStarted);
    _refresh();
    return id;
  }

  Future<String> join({String? groupId, String? inviteToken}) async {
    final id = await _repo.join(groupId: groupId, inviteToken: inviteToken);
    ref.read(analyticsProvider).capture(AnalyticsEvent.groupJoined, {
      'via': inviteToken != null ? 'link' : 'app',
    });
    _refresh(id);
    return id;
  }

  Future<void> leave(String groupId) async {
    await _repo.leave(groupId);
    _refresh(groupId);
  }

  Future<int> addMembers(String groupId, List<String> profileIds) async {
    final n = await _repo.addMembers(groupId, profileIds);
    _refresh(groupId);
    return n;
  }

  Future<void> update(
    String groupId, {
    String? title,
    int? giftCents,
    int? bufferCents,
    DateTime? deadline,
  }) async {
    await _repo.update(
      groupId,
      title: title,
      giftCents: giftCents,
      bufferCents: bufferCents,
      deadline: deadline,
    );
    _refresh(groupId);
  }

  Future<void> setSplit(
    String groupId,
    SplitMode mode, {
    Map<String, int>? shares,
  }) async {
    await _repo.setSplit(groupId, mode, shares: shares);
    _refresh(groupId);
  }

  Future<void> transferOrganizer(String groupId, String memberId) async {
    await _repo.transferOrganizer(groupId, memberId);
    _refresh(groupId);
  }

  Future<int> nudge(String groupId) => _repo.nudge(groupId);

  Future<void> cancel(String groupId) async {
    await _repo.cancel(groupId);
    _refresh(groupId);
  }

  /// Startet den Checkout und öffnet die Zahlungsseite (Stripe) außerhalb der App.
  Future<CheckoutSession> pay(String groupId, PayMethod method) async {
    final session = await _payments.checkout(groupId, method);
    ref.read(analyticsProvider).capture(AnalyticsEvent.paymentStarted, {
      'method': method.name,
    });
    final opened = await ref.read(linkOpenerProvider)(session.url);
    if (!opened) throw const AppFailure.unexpected('checkout not opened');
    return session;
  }

  /// Auszahlungskonto einrichten; öffnet bei Bedarf die Identitätsprüfung.
  Future<PayoutAccountStatus> connectPayoutAccount(String groupId) async {
    final result = await _payments.connectPayoutAccount();
    if (result.url case final url?) {
      await ref.read(linkOpenerProvider)(url);
    }
    _refresh(groupId);
    return result.status;
  }

  Future<void> payout(String groupId, {required bool keepBuffer}) async {
    await _payments.payout(groupId, keepBuffer: keepBuffer);
    _refresh(groupId);
  }

  /// Beleg fotografieren/auswählen und hochladen. false = abgebrochen.
  Future<bool> uploadReceipt(String groupId, {required bool camera}) async {
    final picked = await ref.read(receiptPickerProvider).pick(camera: camera);
    if (picked == null) return false;
    await _repo.uploadReceipt(groupId, picked.bytes, picked.extension);
    _refresh(groupId);
    return true;
  }

  Future<void> markNoticesRead() async {
    await _repo.markNoticesRead();
    ref.invalidate(groupNoticesProvider);
  }
}
