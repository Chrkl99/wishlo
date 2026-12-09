import 'dart:async';
import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../domain/gift_group.dart';

part 'gift_group_repository.g.dart';

/// Geschenkgruppen. Alles läuft über Datenbank-Funktionen; die App schreibt
/// keine Tabellen direkt (Regeln, Beträge und Sichtbarkeit im Backend).
abstract interface class GiftGroupRepository {
  Future<List<GiftGroup>> groups();
  Future<GiftGroup> group(String groupId);
  Future<GroupQuote> quote({
    required int giftCents,
    int bufferCents = 0,
    int members = 1,
  });
  Future<String> start(StartGroupInput input);
  Future<GroupInvite?> invite(String token);
  Future<String> join({String? groupId, String? inviteToken});
  Future<void> leave(String groupId);
  Future<int> addMembers(String groupId, List<String> profileIds);
  Future<void> update(
    String groupId, {
    String? title,
    int? giftCents,
    int? bufferCents,
    DateTime? deadline,
  });
  Future<void> setSplit(
    String groupId,
    SplitMode mode, {
    Map<String, int>? shares,
  });
  Future<void> transferOrganizer(String groupId, String memberId);
  Future<int> nudge(String groupId);
  Future<void> cancel(String groupId);

  /// Beleg hochladen (Ordner = Gruppe) und die Gruppe abschließen.
  Future<void> uploadReceipt(String groupId, Uint8List bytes, String extension);
  Future<String> receiptUrl(String path);
  Future<List<GroupNotice>> notices();
  Future<void> markNoticesRead();

  /// Meldet Änderungen an Topf und Zahlungen (Realtime, RLS gilt).
  Stream<void> changes(String groupId);
}

class SupabaseGiftGroupRepository implements GiftGroupRepository {
  SupabaseGiftGroupRepository(this._client);

  final SupabaseClient _client;

  Map<String, dynamic> _map(Object? v) => (v as Map).cast<String, dynamic>();

  @override
  Future<List<GiftGroup>> groups() => guard(() async {
    final rows = await _client.rpc<List<dynamic>>('get_gift_groups');
    return [for (final r in rows) GiftGroup.fromJson(_map(r))];
  });

  @override
  Future<GiftGroup> group(String groupId) => guard(() async {
    final row = await _client.rpc<Map<String, dynamic>>(
      'get_gift_group',
      params: {'p_group_id': groupId},
    );
    return GiftGroup.fromJson(row);
  });

  @override
  Future<GroupQuote> quote({
    required int giftCents,
    int bufferCents = 0,
    int members = 1,
  }) => guard(() async {
    final row = await _client.rpc<Map<String, dynamic>>(
      'quote_gift_group',
      params: {
        'p_gift_cents': giftCents,
        'p_buffer_cents': bufferCents,
        'p_members': members,
      },
    );
    return GroupQuote.fromJson(row);
  });

  @override
  Future<String> start(StartGroupInput input) => guard(
    () async => await _client.rpc<String>(
      'start_gift_group',
      params: {
        'p_recipient_profile_id': input.recipientProfileId,
        'p_item_id': input.itemId,
        'p_share_token': input.shareToken,
        'p_title': input.title,
        'p_gift_cents': input.giftCents,
        'p_buffer_cents': input.bufferCents,
        'p_deadline': input.deadline.toUtc().toIso8601String(),
      },
    ),
  );

  @override
  Future<GroupInvite?> invite(String token) => guard(() async {
    final row = await _client.rpc<Map<String, dynamic>?>(
      'get_group_invite',
      params: {'p_invite_token': token},
    );
    return row == null ? null : GroupInvite.fromJson(row);
  });

  @override
  Future<String> join({String? groupId, String? inviteToken}) => guard(
    () async => await _client.rpc<String>(
      'join_gift_group',
      params: {'p_group_id': groupId, 'p_invite_token': inviteToken},
    ),
  );

  @override
  Future<void> leave(String groupId) => guard(
    () async => await _client.rpc<void>(
      'leave_gift_group',
      params: {'p_group_id': groupId},
    ),
  );

  @override
  Future<int> addMembers(String groupId, List<String> profileIds) => guard(
    () async => await _client.rpc<int>(
      'add_group_members',
      params: {'p_group_id': groupId, 'p_profile_ids': profileIds},
    ),
  );

  @override
  Future<void> update(
    String groupId, {
    String? title,
    int? giftCents,
    int? bufferCents,
    DateTime? deadline,
  }) => guard(
    () async => await _client.rpc<void>(
      'update_gift_group',
      params: {
        'p_group_id': groupId,
        'p_title': title,
        'p_gift_cents': giftCents,
        'p_buffer_cents': bufferCents,
        'p_deadline': deadline?.toUtc().toIso8601String(),
      },
    ),
  );

  @override
  Future<void> setSplit(
    String groupId,
    SplitMode mode, {
    Map<String, int>? shares,
  }) => guard(
    () async => await _client.rpc<void>(
      'set_group_split',
      params: {
        'p_group_id': groupId,
        'p_mode': mode.dbValue,
        'p_shares': shares,
      },
    ),
  );

  @override
  Future<void> transferOrganizer(String groupId, String memberId) => guard(
    () async => await _client.rpc<void>(
      'transfer_group_organizer',
      params: {'p_group_id': groupId, 'p_member_id': memberId},
    ),
  );

  @override
  Future<int> nudge(String groupId) => guard(
    () async => await _client.rpc<int>(
      'nudge_group_members',
      params: {'p_group_id': groupId},
    ),
  );

  @override
  Future<void> cancel(String groupId) => guard(
    () async => await _client.rpc<int>(
      'cancel_gift_group',
      params: {'p_group_id': groupId},
    ),
  );

  @override
  Future<void> uploadReceipt(
    String groupId,
    Uint8List bytes,
    String extension,
  ) => guard(() async {
    final ext = extension.toLowerCase();
    final path = '$groupId/beleg-${DateTime.now().millisecondsSinceEpoch}.$ext';
    await _client.storage
        .from('receipts')
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: ext == 'pdf' ? 'application/pdf' : 'image/$ext',
          ),
        );
    await _client.rpc<void>(
      'attach_group_receipt',
      params: {'p_group_id': groupId, 'p_path': path},
    );
  });

  @override
  Future<String> receiptUrl(String path) => guard(
    () async =>
        await _client.storage.from('receipts').createSignedUrl(path, 600),
  );

  @override
  Future<List<GroupNotice>> notices() => guard(() async {
    final rows = await _client.rpc<List<dynamic>>('get_notifications');
    return [for (final r in rows) GroupNotice.fromJson(_map(r))];
  });

  @override
  Future<void> markNoticesRead() =>
      guard(() async => await _client.rpc<void>('mark_notifications_read'));

  @override
  Stream<void> changes(String groupId) {
    late final RealtimeChannel channel;
    final controller = StreamController<void>(
      onCancel: () => _client.removeChannel(channel),
    );
    void notify(PostgresChangePayload _) => controller.add(null);
    channel = _client
        .channel('gift-group-$groupId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'gift_groups',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: groupId,
          ),
          callback: notify,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'payments',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'group_id',
            value: groupId,
          ),
          callback: notify,
        )
        .subscribe();
    return controller.stream;
  }
}

@riverpod
GiftGroupRepository giftGroupRepository(Ref ref) =>
    SupabaseGiftGroupRepository(ref.watch(supabaseClientProvider));
