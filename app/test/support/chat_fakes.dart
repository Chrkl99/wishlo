import 'dart:async';

import 'package:wishlo/core/errors/app_failure.dart';
import 'package:wishlo/features/chat/data/chat_media_picker.dart';
import 'package:wishlo/features/chat/data/chat_repository.dart';
import 'package:wishlo/features/chat/domain/chat.dart';

const me = ChatPerson(id: 'p-anna', name: 'Anna', isMe: true);
const carla = ChatPerson(id: 'p-carla', name: 'Carla', handle: 'carla');
const david = ChatPerson(id: 'p-david', name: 'David');

final t0 = DateTime.now().subtract(const Duration(minutes: 10));

Conversation directChat({
  String id = 'c-carla',
  ChatPerson partner = carla,
  ChatRequest request = ChatRequest.none,
  bool blocked = false,
  bool blockedByMe = false,
  int unread = 0,
  bool muted = false,
  DateTime? partnerRead,
  LastMessage? last,
}) {
  final p = ChatPerson(
    id: partner.id,
    name: partner.name,
    handle: partner.handle,
    blocked: blocked || blockedByMe,
    blockedByMe: blockedByMe,
    lastReadAt: partnerRead,
  );
  return Conversation(
    id: id,
    type: ChatType.direct,
    createdAt: t0,
    request: request,
    partner: p,
    unread: unread,
    muted: muted,
    lastMessage: last,
    membersCount: 2,
    members: [me, p],
  );
}

Conversation groupChat({
  String id = 'c-group',
  String title = 'Wichteln',
  List<ChatPerson> others = const [carla, david],
  LastMessage? last,
}) => Conversation(
  id: id,
  type: ChatType.group,
  title: title,
  createdAt: t0,
  membersCount: others.length + 1,
  members: [me, ...others],
  lastMessage: last,
);

Conversation giftChat({String id = 'c-gift'}) => Conversation(
  id: id,
  type: ChatType.giftGroup,
  createdAt: t0,
  membersCount: 2,
  members: const [me, carla],
  giftGroup: const ChatGiftGroup(
    id: 'g-1',
    title: 'Espressomaschine',
    recipientName: 'David',
  ),
);

ChatMessage msg(
  String id,
  String body, {
  String conversationId = 'c-carla',
  ChatPerson sender = carla,
  DateTime? at,
  MessageType type = MessageType.text,
  List<MessageReaction> reactions = const [],
  bool deleted = false,
  SharedProduct? product,
  SharedVideo? video,
}) => ChatMessage(
  id: id,
  conversationId: conversationId,
  type: type,
  body: deleted ? null : body,
  createdAt: at ?? t0,
  isMine: sender.id == me.id,
  sender: sender,
  reactions: reactions,
  deleted: deleted,
  sharedProduct: product,
  sharedVideo: video,
);

class FakeChatChannel implements ChatChannel {
  final controller = StreamController<ChatEvent>.broadcast();
  final typingSent = <TypingSignal>[];
  var closed = false;

  @override
  Stream<ChatEvent> get events => controller.stream;

  @override
  void sendTyping(TypingSignal signal) => typingSent.add(signal);

  @override
  Future<void> close() async {
    closed = true;
    await controller.close();
  }
}

/// Chats im Speicher. Regeln (Löschfenster, Blockieren) nur so weit, wie
/// die Oberfläche sie braucht.
class FakeChatRepository implements ChatRepository {
  FakeChatRepository({
    List<Conversation> conversations = const [],
    Map<String, List<ChatMessage>> messages = const {},
  }) : chats = [...conversations],
       store = {
         for (final e in messages.entries) e.key: [...e.value],
       };

  final List<Conversation> chats;

  /// Nachrichten je Chat, älteste zuerst.
  final Map<String, List<ChatMessage>> store;
  final channels = <String, FakeChatChannel>{};
  final sent = <(String, OutgoingMessage)>[];
  final uploads = <String>[];
  final reactions = <(String, String?)>[];
  final reports = <String>[];
  final read = <String>[];
  final blockedIds = <String>{};
  final shared = <(String, String?, String?)>[];
  AppFailure? failSend;
  AppFailure? failDelete;
  var _n = 0;

  Conversation _conv(String id) => chats.firstWhere(
    (c) => c.id == id,
    orElse: () => throw const AppFailure.notFound(),
  );

  void _replace(Conversation c) {
    final i = chats.indexWhere((x) => x.id == c.id);
    chats[i] = c;
  }

  @override
  Future<List<Conversation>> conversations() async => [...chats];

  @override
  Future<Conversation> conversation(String id) async => _conv(id);

  @override
  Future<int> unreadCount() async => chats.where((c) => c.unread > 0).length;

  @override
  Future<List<ChatMessage>> messages(
    String conversationId, {
    DateTime? before,
  }) async {
    final list = (store[conversationId] ?? const [])
        .where((m) => before == null || m.createdAt.isBefore(before))
        .toList()
        .reversed
        .take(50)
        .toList();
    return list;
  }

  @override
  Future<ChatMessage?> message(String messageId) async {
    for (final list in store.values) {
      for (final m in list) {
        if (m.id == messageId) return m;
      }
    }
    return null;
  }

  @override
  Future<String> startDirect(String profileId) async {
    final existing = chats.where((c) => c.partner?.id == profileId).firstOrNull;
    if (existing != null) return existing.id;
    final id = 'c-new-${_n++}';
    chats.add(
      directChat(
        id: id,
        partner: ChatPerson(id: profileId, name: profileId),
      ),
    );
    return id;
  }

  @override
  Future<String> createGroup(String title, List<String> profileIds) async {
    final id = 'c-group-${_n++}';
    chats.add(
      groupChat(
        id: id,
        title: title,
        others: [for (final p in profileIds) ChatPerson(id: p, name: p)],
      ),
    );
    return id;
  }

  @override
  Future<int> addMembers(String conversationId, List<String> ids) async =>
      ids.length;

  @override
  Future<void> rename(String conversationId, String title) async =>
      _replace(_conv(conversationId).copyWith(title: title));

  @override
  Future<void> leave(String conversationId) async =>
      chats.removeWhere((c) => c.id == conversationId);

  @override
  Future<void> respondRequest(
    String conversationId, {
    required bool accept,
  }) async {
    if (accept) {
      _replace(_conv(conversationId).copyWith(request: ChatRequest.none));
    } else {
      chats.removeWhere((c) => c.id == conversationId);
    }
  }

  @override
  Future<String?> giftGroupChat(String groupId) async =>
      chats.where((c) => c.giftGroup?.id == groupId).firstOrNull?.id;

  @override
  Future<ChatMessage> send(String conversationId, OutgoingMessage m) async {
    if (failSend != null) throw failSend!;
    sent.add((conversationId, m));
    final message = ChatMessage(
      id: 'm-sent-${_n++}',
      conversationId: conversationId,
      clientId: m.clientId,
      type: m.type,
      body: m.body,
      mediaPath: m.mediaPath,
      mediaWidth: m.mediaWidth,
      mediaHeight: m.mediaHeight,
      createdAt: DateTime.now(),
      isMine: true,
      sender: me,
    );
    (store[conversationId] ??= []).add(message);
    return message;
  }

  @override
  Future<String> uploadMedia(
    String conversationId,
    String filePath, {
    required String extension,
    required String contentType,
  }) async {
    uploads.add(filePath);
    return '$conversationId/upload.$extension';
  }

  @override
  Future<String> mediaUrl(String path) async => 'https://media.test/$path';

  @override
  Future<void> delete(String messageId) async {
    if (failDelete != null) throw failDelete!;
    for (final list in store.values) {
      final i = list.indexWhere((m) => m.id == messageId);
      if (i >= 0) list[i] = list[i].copyWith(deleted: true);
    }
  }

  @override
  Future<void> react(String messageId, String? emoji) async {
    reactions.add((messageId, emoji));
    for (final list in store.values) {
      final i = list.indexWhere((m) => m.id == messageId);
      if (i >= 0) {
        list[i] = list[i].copyWith(
          reactions: emoji == null
              ? const []
              : [MessageReaction(emoji, 1, mine: true)],
        );
      }
    }
  }

  @override
  Future<void> markRead(String conversationId) async {
    read.add(conversationId);
    final c = chats.where((x) => x.id == conversationId).firstOrNull;
    if (c != null) _replace(c.copyWith(unread: 0));
  }

  @override
  Future<void> setMuted(String conversationId, DateTime? until) async =>
      _replace(_conv(conversationId).copyWith(muted: until != null));

  @override
  Future<void> block(String profileId) async {
    blockedIds.add(profileId);
    for (final c in [...chats]) {
      if (c.partner?.id == profileId) {
        _replace(directChat(id: c.id, partner: c.partner!, blockedByMe: true));
      }
    }
  }

  @override
  Future<void> unblock(String profileId) async {
    blockedIds.remove(profileId);
    for (final c in [...chats]) {
      if (c.partner?.id == profileId) {
        _replace(directChat(id: c.id, partner: c.partner!));
      }
    }
  }

  @override
  Future<List<ChatPerson>> blocked() async => [
    for (final id in blockedIds) ChatPerson(id: id, name: id),
  ];

  @override
  Future<void> reportMessage(String messageId, String reason) async =>
      reports.add('message:$messageId:$reason');

  @override
  Future<void> reportProfile(String profileId, String reason) async =>
      reports.add('profile:$profileId:$reason');

  final inbox = StreamController<void>.broadcast();

  @override
  Stream<void> inboxChanges() => inbox.stream;

  @override
  ChatChannel open(String conversationId) =>
      channels[conversationId] = FakeChatChannel();

  /// Jemand anderes schreibt (wie über Realtime).
  void receive(ChatMessage m) {
    (store[m.conversationId] ??= []).add(m);
    channels[m.conversationId]?.controller.add(MessageInserted(m.id));
  }
}

class FakeChatMediaPicker implements ChatMediaPicker {
  FakeChatMediaPicker({this.result});

  PickedChatMedia? result;
  final picks = <ChatMediaKind>[];

  @override
  Future<PickedChatMedia?> pick(
    ChatMediaKind kind, {
    required bool camera,
  }) async {
    picks.add(kind);
    return result;
  }
}
