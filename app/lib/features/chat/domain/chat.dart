/// Chat: Einzel-, Gruppen- und Geschenkgruppen-Chats. Regeln (wer darf wem
/// schreiben, Blockieren, Löschfenster) prüft das Backend; hier nur Modelle
/// und Darstellungslogik.
library;

enum ChatType {
  direct,
  group,
  giftGroup;

  static ChatType fromDb(Object? v) => switch (v) {
    'group' => ChatType.group,
    'gift_group' => ChatType.giftGroup,
    _ => ChatType.direct,
  };
}

/// Nachrichtenanfrage zwischen Nicht-Freunden.
enum ChatRequest {
  none,
  incoming,
  outgoing;

  static ChatRequest fromDb(Object? v) => switch (v) {
    'incoming' => ChatRequest.incoming,
    'outgoing' => ChatRequest.outgoing,
    _ => ChatRequest.none,
  };
}

enum MessageType {
  text('text'),
  image('image'),
  video('video'),
  sharedVideo('shared_video'),
  sharedProduct('shared_product');

  const MessageType(this.dbValue);
  final String dbValue;

  static MessageType fromDb(Object? v) => MessageType.values.firstWhere(
    (t) => t.dbValue == v,
    orElse: () => MessageType.text,
  );
}

/// Feste Reaktionen (wie im Backend).
const chatReactions = ['❤️', '😂', '😮', '😢', '👍', '🎁'];

abstract final class ChatLimits {
  static const deleteWindow = Duration(minutes: 60);
  static const maxVideo = Duration(minutes: 2);
  static const maxImageBytes = 20 * 1024 * 1024;
  static const maxVideoBytes = 100 * 1024 * 1024;
  static const maxText = 4000;
  static const requestMessages = 3;

  /// Wie oft „schreibt…“ höchstens gesendet wird.
  static const typingThrottle = Duration(seconds: 3);

  /// So lange bleibt „schreibt…“ ohne neues Signal stehen.
  static const typingTimeout = Duration(seconds: 5);
}

DateTime? _date(Object? v) =>
    v == null ? null : DateTime.parse(v as String).toLocal();

Map<String, dynamic>? _map(Object? v) =>
    v == null ? null : (v as Map).cast<String, dynamic>();

class ChatPerson {
  const ChatPerson({
    required this.id,
    required this.name,
    this.handle,
    this.avatarUrl,
    this.avatarPreset,
    this.isMe = false,
    this.lastReadAt,
    this.blocked = false,
    this.blockedByMe = false,
    this.isFriend = false,
  });

  final String id;
  final String name;
  final String? handle;
  final String? avatarUrl;
  final String? avatarPreset;
  final bool isMe;
  final DateTime? lastReadAt;

  /// Blockiert in irgendeine Richtung (dann kann niemand schreiben).
  final bool blocked;
  final bool blockedByMe;
  final bool isFriend;

  factory ChatPerson.fromJson(Map<String, dynamic> j) => ChatPerson(
    id: j['id'] as String,
    name: (j['name'] as String?) ?? '',
    handle: j['handle'] as String?,
    avatarUrl: j['avatar_url'] as String?,
    avatarPreset: j['avatar_preset'] as String?,
    isMe: j['is_me'] as bool? ?? false,
    lastReadAt: _date(j['last_read_at']),
    blocked: j['blocked'] as bool? ?? (j['blocked_by_me'] as bool? ?? false),
    blockedByMe: j['blocked_by_me'] as bool? ?? false,
    isFriend: j['is_friend'] as bool? ?? false,
  );
}

class ChatGiftGroup {
  const ChatGiftGroup({
    required this.id,
    required this.title,
    required this.recipientName,
    this.imageUrl,
  });

  final String id;
  final String title;
  final String recipientName;
  final String? imageUrl;

  factory ChatGiftGroup.fromJson(Map<String, dynamic> j) => ChatGiftGroup(
    id: j['id'] as String,
    title: (j['title'] as String?) ?? '',
    recipientName: (j['recipient_name'] as String?) ?? '',
    imageUrl: j['image_url'] as String?,
  );
}

class LastMessage {
  const LastMessage({
    required this.type,
    required this.createdAt,
    this.preview,
    this.deleted = false,
    this.isMine = false,
    this.senderName,
  });

  final MessageType type;
  final String? preview;
  final bool deleted;
  final bool isMine;
  final String? senderName;
  final DateTime createdAt;

  factory LastMessage.fromJson(Map<String, dynamic> j) => LastMessage(
    type: MessageType.fromDb(j['type']),
    preview: j['preview'] as String?,
    deleted: j['deleted'] as bool? ?? false,
    isMine: j['is_mine'] as bool? ?? false,
    senderName: j['sender_name'] as String?,
    createdAt: _date(j['created_at'])!,
  );
}

class Conversation {
  const Conversation({
    required this.id,
    required this.type,
    required this.createdAt,
    this.title,
    this.request = ChatRequest.none,
    this.muted = false,
    this.lastReadAt,
    this.membersCount = 0,
    this.partner,
    this.giftGroup,
    this.lastMessage,
    this.unread = 0,
    this.members = const [],
  });

  final String id;
  final ChatType type;
  final String? title;
  final ChatRequest request;
  final bool muted;
  final DateTime? lastReadAt;
  final int membersCount;

  /// Gegenüber im Einzelchat.
  final ChatPerson? partner;
  final ChatGiftGroup? giftGroup;
  final LastMessage? lastMessage;
  final int unread;
  final DateTime createdAt;

  /// Nur in der Einzelansicht geladen.
  final List<ChatPerson> members;

  DateTime get activityAt => lastMessage?.createdAt ?? createdAt;

  /// Schreiben gesperrt: blockiert oder eigene Anfrage ausgeschöpft.
  bool get blocked => partner?.blocked ?? false;

  bool get isDirect => type == ChatType.direct;

  factory Conversation.fromJson(Map<String, dynamic> j) => Conversation(
    id: j['id'] as String,
    type: ChatType.fromDb(j['type']),
    title: j['title'] as String?,
    createdAt: _date(j['created_at'])!,
    request: ChatRequest.fromDb(j['request']),
    muted: j['muted'] as bool? ?? false,
    lastReadAt: _date(j['last_read_at']),
    membersCount: (j['members_count'] as num?)?.toInt() ?? 0,
    partner: _map(j['partner']) == null
        ? null
        : ChatPerson.fromJson(_map(j['partner'])!),
    giftGroup: _map(j['gift_group']) == null
        ? null
        : ChatGiftGroup.fromJson(_map(j['gift_group'])!),
    lastMessage: _map(j['last_message']) == null
        ? null
        : LastMessage.fromJson(_map(j['last_message'])!),
    unread: (j['unread'] as num?)?.toInt() ?? 0,
    members: [
      for (final m in (j['members'] as List?) ?? const [])
        ChatPerson.fromJson((m as Map).cast<String, dynamic>()),
    ],
  );

  Conversation copyWith({
    bool? muted,
    int? unread,
    ChatRequest? request,
    String? title,
  }) => Conversation(
    id: id,
    type: type,
    title: title ?? this.title,
    createdAt: createdAt,
    request: request ?? this.request,
    muted: muted ?? this.muted,
    lastReadAt: lastReadAt,
    membersCount: membersCount,
    partner: partner,
    giftGroup: giftGroup,
    lastMessage: lastMessage,
    unread: unread ?? this.unread,
    members: members,
  );
}

class SharedVideo {
  const SharedVideo({
    required this.id,
    this.playbackId,
    this.thumbnailUrl,
    this.caption,
    this.productId,
    this.productTitle,
    this.available = true,
  });

  final String id;
  final String? productId;
  final String? playbackId;
  final String? thumbnailUrl;
  final String? caption;
  final String? productTitle;

  /// Gelöscht oder für mich nicht sichtbar → Platzhalter.
  final bool available;

  factory SharedVideo.fromJson(Map<String, dynamic> j) => SharedVideo(
    id: j['id'] as String,
    playbackId: j['playback_id'] as String?,
    thumbnailUrl: j['thumbnail_url'] as String?,
    caption: j['caption'] as String?,
    productId: j['product_id'] as String?,
    productTitle: j['product_title'] as String?,
    available: j['available'] as bool? ?? false,
  );
}

class SharedProduct {
  const SharedProduct({
    required this.id,
    required this.title,
    this.brand,
    this.imageUrl,
    this.priceFromCents,
  });

  final String id;
  final String title;
  final String? brand;
  final String? imageUrl;
  final int? priceFromCents;

  factory SharedProduct.fromJson(Map<String, dynamic> j) => SharedProduct(
    id: j['id'] as String,
    title: (j['title'] as String?) ?? '',
    brand: j['brand'] as String?,
    imageUrl: j['image_url'] as String?,
    priceFromCents: (j['price_from_cents'] as num?)?.toInt(),
  );
}

class MessageReaction {
  const MessageReaction(this.emoji, this.count, {this.mine = false});

  final String emoji;
  final int count;
  final bool mine;

  factory MessageReaction.fromJson(Map<String, dynamic> j) => MessageReaction(
    j['emoji'] as String,
    (j['count'] as num).toInt(),
    mine: j['mine'] as bool? ?? false,
  );
}

/// Status einer eigenen Nachricht, solange sie unterwegs ist.
enum SendState { sent, sending, failed }

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.type,
    required this.createdAt,
    this.clientId,
    this.body,
    this.mediaPath,
    this.mediaWidth,
    this.mediaHeight,
    this.mediaDurationMs,
    this.deleted = false,
    this.isMine = false,
    this.sender,
    this.sharedVideo,
    this.sharedProduct,
    this.reactions = const [],
    this.state = SendState.sent,
  });

  /// Lokal (noch nicht gesendet): `local-<clientId>`.
  final String id;
  final String conversationId;
  final String? clientId;
  final MessageType type;
  final String? body;
  final String? mediaPath;
  final int? mediaWidth;
  final int? mediaHeight;
  final int? mediaDurationMs;
  final DateTime createdAt;
  final bool deleted;
  final bool isMine;
  final ChatPerson? sender;
  final SharedVideo? sharedVideo;
  final SharedProduct? sharedProduct;
  final List<MessageReaction> reactions;
  final SendState state;

  bool get isLocal => state != SendState.sent;

  /// Eigene Nachricht innerhalb des Zeitfensters für „für alle löschen“.
  bool canDelete(DateTime now) =>
      isMine &&
      !deleted &&
      !isLocal &&
      now.difference(createdAt) < ChatLimits.deleteWindow;

  double? get aspectRatio => (mediaWidth ?? 0) > 0 && (mediaHeight ?? 0) > 0
      ? mediaWidth! / mediaHeight!
      : null;

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
    id: j['id'] as String,
    conversationId: j['conversation_id'] as String,
    clientId: j['client_id'] as String?,
    type: MessageType.fromDb(j['type']),
    body: j['body'] as String?,
    mediaPath: j['media_path'] as String?,
    mediaWidth: (j['media_width'] as num?)?.toInt(),
    mediaHeight: (j['media_height'] as num?)?.toInt(),
    mediaDurationMs: (j['media_duration_ms'] as num?)?.toInt(),
    createdAt: _date(j['created_at'])!,
    deleted: j['deleted'] as bool? ?? false,
    isMine: j['is_mine'] as bool? ?? false,
    sender: _map(j['sender']) == null
        ? null
        : ChatPerson.fromJson(_map(j['sender'])!),
    sharedVideo: _map(j['shared_video']) == null
        ? null
        : SharedVideo.fromJson(_map(j['shared_video'])!),
    sharedProduct: _map(j['shared_product']) == null
        ? null
        : SharedProduct.fromJson(_map(j['shared_product'])!),
    reactions: [
      for (final r in (j['reactions'] as List?) ?? const [])
        MessageReaction.fromJson((r as Map).cast<String, dynamic>()),
    ],
  );

  ChatMessage copyWith({
    SendState? state,
    List<MessageReaction>? reactions,
    bool? deleted,
  }) => ChatMessage(
    id: id,
    conversationId: conversationId,
    clientId: clientId,
    type: type,
    body: deleted == true ? null : body,
    mediaPath: deleted == true ? null : mediaPath,
    mediaWidth: mediaWidth,
    mediaHeight: mediaHeight,
    mediaDurationMs: mediaDurationMs,
    createdAt: createdAt,
    deleted: deleted ?? this.deleted,
    isMine: isMine,
    sender: sender,
    sharedVideo: deleted == true ? null : sharedVideo,
    sharedProduct: deleted == true ? null : sharedProduct,
    reactions: deleted == true ? const [] : (reactions ?? this.reactions),
    state: state ?? this.state,
  );
}

/// Was gesendet werden soll. Bilder/Videos sind vorher hochgeladen.
class OutgoingMessage {
  const OutgoingMessage({
    required this.clientId,
    required this.type,
    this.body,
    this.mediaPath,
    this.mediaWidth,
    this.mediaHeight,
    this.mediaDurationMs,
    this.sharedVideoId,
    this.sharedProductId,
  });

  final String clientId;
  final MessageType type;
  final String? body;
  final String? mediaPath;
  final int? mediaWidth;
  final int? mediaHeight;
  final int? mediaDurationMs;
  final String? sharedVideoId;
  final String? sharedProductId;
}

/// Neueste zuerst; Server-Nachrichten ersetzen lokale mit gleicher clientId,
/// doppelte IDs werden zusammengeführt (Realtime und Antwort können beide kommen).
List<ChatMessage> mergeMessages(
  List<ChatMessage> current,
  Iterable<ChatMessage> incoming,
) {
  final byId = <String, ChatMessage>{for (final m in current) m.id: m};
  for (final m in incoming) {
    if (m.clientId != null) byId.remove('local-${m.clientId}');
    byId[m.id] = m;
  }
  final list = byId.values.toList()
    ..sort((a, b) {
      // Lokale (noch unterwegs) immer ganz unten im Chat = vorne in der Liste
      if (a.isLocal != b.isLocal) return a.isLocal ? -1 : 1;
      final c = b.createdAt.compareTo(a.createdAt);
      return c != 0 ? c : b.id.compareTo(a.id);
    });
  return list;
}

/// Lesebestätigung für eine eigene Nachricht: wie viele der anderen sie
/// gelesen haben (Einzelchat: 0 oder 1).
int readCount(ChatMessage message, List<ChatPerson> members) {
  if (!message.isMine || message.isLocal) return 0;
  return members
      .where(
        (m) =>
            !m.isMe &&
            m.lastReadAt != null &&
            !m.lastReadAt!.isBefore(message.createdAt),
      )
      .length;
}

/// Die neueste eigene Nachricht, die gelesen wurde (dort steht „Gelesen“).
String? lastReadOwnMessageId(
  List<ChatMessage> newestFirst,
  List<ChatPerson> members,
) {
  for (final m in newestFirst) {
    if (m.isMine && !m.isLocal && readCount(m, members) > 0) return m.id;
  }
  return null;
}

/// Wer gerade tippt (Profil-ID → Name, mit Zeitstempel).
class TypingSignal {
  const TypingSignal(this.profileId, this.name);

  final String profileId;
  final String name;
}

/// Ereignisse im offenen Chat (Realtime).
sealed class ChatEvent {
  const ChatEvent();
}

class MessageInserted extends ChatEvent {
  const MessageInserted(this.messageId);
  final String messageId;
}

class MessageUpdated extends ChatEvent {
  const MessageUpdated(this.messageId);
  final String messageId;
}

/// Lesestand, Mitglieder oder Reaktionen haben sich geändert.
class ChatMetaChanged extends ChatEvent {
  const ChatMetaChanged({this.messageId});

  /// Bei Reaktionen: die betroffene Nachricht.
  final String? messageId;
}

class TypingReceived extends ChatEvent {
  const TypingReceived(this.signal);
  final TypingSignal signal;
}
