import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../domain/chat.dart';

part 'chat_repository.g.dart';

/// Offener Chat: Realtime-Ereignisse und Tipp-Signal senden.
abstract interface class ChatChannel {
  Stream<ChatEvent> get events;
  void sendTyping(TypingSignal signal);
  Future<void> close();
}

/// Chats. Alles läuft über Datenbank-Funktionen (Regeln im Backend); Bilder
/// und Videos liegen im privaten Bucket `chat-media/<chat>/<datei>`.
abstract interface class ChatRepository {
  Future<List<Conversation>> conversations();
  Future<Conversation> conversation(String id);
  Future<int> unreadCount();

  /// Neueste zuerst, seitenweise über [before].
  Future<List<ChatMessage>> messages(String conversationId, {DateTime? before});
  Future<ChatMessage?> message(String messageId);

  Future<String> startDirect(String profileId);
  Future<String> createGroup(String title, List<String> profileIds);
  Future<int> addMembers(String conversationId, List<String> profileIds);
  Future<void> rename(String conversationId, String title);
  Future<void> leave(String conversationId);
  Future<void> respondRequest(String conversationId, {required bool accept});
  Future<String?> giftGroupChat(String groupId);

  Future<ChatMessage> send(String conversationId, OutgoingMessage message);

  /// Lädt eine Datei hoch und liefert den Speicherpfad für [send].
  Future<String> uploadMedia(
    String conversationId,
    String filePath, {
    required String extension,
    required String contentType,
  });
  Future<String> mediaUrl(String path);

  Future<void> delete(String messageId);
  Future<void> react(String messageId, String? emoji);
  Future<void> markRead(String conversationId);
  Future<void> setMuted(String conversationId, DateTime? until);

  Future<void> block(String profileId);
  Future<void> unblock(String profileId);
  Future<List<ChatPerson>> blocked();
  Future<void> reportMessage(String messageId, String reason);
  Future<void> reportProfile(String profileId, String reason);

  /// Irgendein Chat hat sich geändert (Liste und Badge neu laden).
  Stream<void> inboxChanges();
  ChatChannel open(String conversationId);
}

String newClientId([Random? random]) {
  final r = random ?? Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}

class SupabaseChatRepository implements ChatRepository {
  SupabaseChatRepository(this._client);

  final SupabaseClient _client;
  final _random = Random();

  Map<String, dynamic> _map(Object? v) => (v as Map).cast<String, dynamic>();

  @override
  Future<List<Conversation>> conversations() => guard(() async {
    final rows = await _client.rpc<List<dynamic>>('get_conversations');
    return [for (final r in rows) Conversation.fromJson(_map(r))];
  });

  @override
  Future<Conversation> conversation(String id) => guard(() async {
    final row = await _client.rpc<Map<String, dynamic>>(
      'get_conversation',
      params: {'p_conversation_id': id},
    );
    return Conversation.fromJson(row);
  });

  @override
  Future<int> unreadCount() =>
      guard(() async => await _client.rpc<int>('get_unread_chats'));

  @override
  Future<List<ChatMessage>> messages(
    String conversationId, {
    DateTime? before,
  }) => guard(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'get_messages',
      params: {
        'p_conversation_id': conversationId,
        'p_before': before?.toUtc().toIso8601String(),
        'p_limit': 50,
      },
    );
    return [for (final r in rows) ChatMessage.fromJson(_map(r))];
  });

  @override
  Future<ChatMessage?> message(String messageId) => guard(() async {
    final row = await _client.rpc<Map<String, dynamic>?>(
      'get_message',
      params: {'p_message_id': messageId},
    );
    return row == null ? null : ChatMessage.fromJson(row);
  });

  @override
  Future<String> startDirect(String profileId) => guard(
    () async => await _client.rpc<String>(
      'start_direct_chat',
      params: {'p_profile_id': profileId},
    ),
  );

  @override
  Future<String> createGroup(String title, List<String> profileIds) => guard(
    () async => await _client.rpc<String>(
      'create_group_chat',
      params: {'p_title': title, 'p_profile_ids': profileIds},
    ),
  );

  @override
  Future<int> addMembers(String conversationId, List<String> profileIds) =>
      guard(
        () async => await _client.rpc<int>(
          'add_chat_members',
          params: {
            'p_conversation_id': conversationId,
            'p_profile_ids': profileIds,
          },
        ),
      );

  @override
  Future<void> rename(String conversationId, String title) => guard(
    () => _client.rpc<void>(
      'rename_group_chat',
      params: {'p_conversation_id': conversationId, 'p_title': title},
    ),
  );

  @override
  Future<void> leave(String conversationId) => guard(
    () => _client.rpc<void>(
      'leave_conversation',
      params: {'p_conversation_id': conversationId},
    ),
  );

  @override
  Future<void> respondRequest(String conversationId, {required bool accept}) =>
      guard(
        () => _client.rpc<void>(
          'respond_chat_request',
          params: {'p_conversation_id': conversationId, 'p_accept': accept},
        ),
      );

  @override
  Future<String?> giftGroupChat(String groupId) => guard(
    () async => await _client.rpc<String?>(
      'get_gift_group_chat',
      params: {'p_group_id': groupId},
    ),
  );

  @override
  Future<ChatMessage> send(String conversationId, OutgoingMessage m) =>
      guard(() async {
        final row = await _client.rpc<Map<String, dynamic>>(
          'send_message',
          params: {
            'p_conversation_id': conversationId,
            'p_type': m.type.dbValue,
            'p_body': m.body,
            'p_media_path': m.mediaPath,
            'p_media_width': m.mediaWidth,
            'p_media_height': m.mediaHeight,
            'p_media_duration_ms': m.mediaDurationMs,
            'p_shared_video_id': m.sharedVideoId,
            'p_shared_product_id': m.sharedProductId,
            'p_client_id': m.clientId,
          },
        );
        return ChatMessage.fromJson(row);
      });

  @override
  Future<String> uploadMedia(
    String conversationId,
    String filePath, {
    required String extension,
    required String contentType,
  }) => guard(() async {
    final path =
        '$conversationId/${DateTime.now().millisecondsSinceEpoch}-'
        '${_random.nextInt(1 << 32)}.${extension.toLowerCase()}';
    await _client.storage
        .from('chat-media')
        .upload(
          path,
          File(filePath),
          fileOptions: FileOptions(contentType: contentType),
        );
    return path;
  });

  @override
  Future<String> mediaUrl(String path) => guard(
    () => _client.storage.from('chat-media').createSignedUrl(path, 3600),
  );

  @override
  Future<void> delete(String messageId) => guard(
    () => _client.rpc<void>(
      'delete_message',
      params: {'p_message_id': messageId},
    ),
  );

  @override
  Future<void> react(String messageId, String? emoji) => guard(
    () => _client.rpc<void>(
      'react_to_message',
      params: {'p_message_id': messageId, 'p_emoji': emoji},
    ),
  );

  @override
  Future<void> markRead(String conversationId) => guard(
    () => _client.rpc<void>(
      'mark_conversation_read',
      params: {'p_conversation_id': conversationId},
    ),
  );

  @override
  Future<void> setMuted(String conversationId, DateTime? until) => guard(
    () => _client.rpc<void>(
      'set_conversation_muted',
      params: {
        'p_conversation_id': conversationId,
        'p_until': until?.toUtc().toIso8601String(),
      },
    ),
  );

  @override
  Future<void> block(String profileId) => guard(
    () =>
        _client.rpc<void>('block_profile', params: {'p_profile_id': profileId}),
  );

  @override
  Future<void> unblock(String profileId) => guard(
    () => _client.rpc<void>(
      'unblock_profile',
      params: {'p_profile_id': profileId},
    ),
  );

  @override
  Future<List<ChatPerson>> blocked() => guard(() async {
    final rows = await _client.rpc<List<dynamic>>('get_blocked_profiles');
    return [for (final r in rows) ChatPerson.fromJson(_map(r))];
  });

  @override
  Future<void> reportMessage(String messageId, String reason) => guard(
    () => _client.rpc<void>(
      'report_chat',
      params: {
        'p_target_type': 'message',
        'p_target_id': messageId,
        'p_reason': reason,
      },
    ),
  );

  @override
  Future<void> reportProfile(String profileId, String reason) => guard(
    () => _client.rpc<void>(
      'report_chat',
      params: {
        'p_target_type': 'profile',
        'p_target_id': profileId,
        'p_reason': reason,
      },
    ),
  );

  @override
  Stream<void> inboxChanges() {
    late final RealtimeChannel channel;
    final controller = StreamController<void>(
      onCancel: () => _client.removeChannel(channel),
    );
    void notify(PostgresChangePayload _) => controller.add(null);
    // RLS gilt auch für Realtime: es kommen nur Änderungen meiner Chats.
    channel = _client
        .channel('chat-inbox')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'messages',
          callback: notify,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'conversation_members',
          callback: notify,
        )
        .subscribe();
    return controller.stream;
  }

  @override
  ChatChannel open(String conversationId) =>
      _SupabaseChatChannel(_client, conversationId);
}

class _SupabaseChatChannel implements ChatChannel {
  _SupabaseChatChannel(this._client, String conversationId) {
    final filter = PostgresChangeFilter(
      type: PostgresChangeFilterType.eq,
      column: 'conversation_id',
      value: conversationId,
    );
    _changes = _client
        .channel('chat-db-$conversationId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: filter,
          callback: (p) => _add(MessageInserted(p.newRecord['id'] as String)),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'messages',
          filter: filter,
          callback: (p) => _add(MessageUpdated(p.newRecord['id'] as String)),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'conversation_members',
          filter: filter,
          callback: (_) => _add(const ChatMetaChanged()),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'message_reactions',
          callback: (p) => _add(
            ChatMetaChanged(
              messageId:
                  (p.newRecord['message_id'] ?? p.oldRecord['message_id'])
                      as String?,
            ),
          ),
        )
        .subscribe();
    // Tipp-Anzeige über einen privaten Broadcast-Kanal (nur Mitglieder, RLS)
    _typing = _client
        .channel(
          'chat:$conversationId',
          opts: const RealtimeChannelConfig(private: true),
        )
        .onBroadcast(
          event: 'typing',
          callback: (payload) {
            final id = payload['profile_id'];
            final name = payload['name'];
            if (id is String && name is String) {
              _add(TypingReceived(TypingSignal(id, name)));
            }
          },
        )
        .subscribe();
  }

  final SupabaseClient _client;
  late final RealtimeChannel _changes;
  late final RealtimeChannel _typing;
  final _events = StreamController<ChatEvent>.broadcast();

  void _add(ChatEvent e) {
    if (!_events.isClosed) _events.add(e);
  }

  @override
  Stream<ChatEvent> get events => _events.stream;

  @override
  void sendTyping(TypingSignal signal) {
    unawaited(
      _typing.sendBroadcastMessage(
        event: 'typing',
        payload: {'profile_id': signal.profileId, 'name': signal.name},
      ),
    );
  }

  @override
  Future<void> close() async {
    await _client.removeChannel(_changes);
    await _client.removeChannel(_typing);
    await _events.close();
  }
}

@riverpod
ChatRepository chatRepository(Ref ref) =>
    SupabaseChatRepository(ref.watch(supabaseClientProvider));
