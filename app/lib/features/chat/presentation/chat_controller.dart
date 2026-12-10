import 'dart:async';

import 'package:clock/clock.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/analytics/analytics.dart';
import '../../../core/errors/app_failure.dart';
import '../../profile/presentation/my_profiles_controller.dart';
import '../data/chat_media_picker.dart';
import '../data/chat_repository.dart';
import '../domain/chat.dart';

part 'chat_controller.g.dart';

/// Zählt Realtime-Änderungen an meinen Chats (Liste/Badge neu laden).
@riverpod
Stream<int> chatInboxChanges(Ref ref) async* {
  var n = 0;
  await for (final _ in ref.watch(chatRepositoryProvider).inboxChanges()) {
    yield ++n;
  }
}

/// Alle Chats, neueste Aktivität zuerst.
@riverpod
Future<List<Conversation>> conversations(Ref ref) async {
  ref.watch(chatInboxChangesProvider);
  final list = await ref.watch(chatRepositoryProvider).conversations();
  return [...list]..sort((a, b) => b.activityAt.compareTo(a.activityAt));
}

/// Badge am Tab: Chats mit Ungelesenem (stummgeschaltete zählen nicht).
@riverpod
int unreadChats(Ref ref) {
  final list = ref.watch(conversationsProvider).value ?? const [];
  return list.where((c) => c.unread > 0 && !c.muted).length;
}

@riverpod
Future<List<ChatPerson>> blockedProfiles(Ref ref) =>
    ref.watch(chatRepositoryProvider).blocked();

class ChatState {
  const ChatState({
    required this.conversation,
    this.messages = const [],
    this.hasMore = true,
    this.loadingMore = false,
    this.typing = const {},
  });

  final Conversation conversation;

  /// Neueste zuerst.
  final List<ChatMessage> messages;
  final bool hasMore;
  final bool loadingMore;

  /// Profil-ID → Name, wer gerade tippt.
  final Map<String, String> typing;

  /// Ob ich schreiben darf (Anzeige; das Backend prüft selbst).
  bool get canWrite {
    if (conversation.blocked) return false;
    if (conversation.request == ChatRequest.outgoing) {
      final mine = messages.where((m) => m.isMine && !m.deleted).length;
      return mine < ChatLimits.requestMessages;
    }
    return true;
  }

  ChatState copyWith({
    Conversation? conversation,
    List<ChatMessage>? messages,
    bool? hasMore,
    bool? loadingMore,
    Map<String, String>? typing,
  }) => ChatState(
    conversation: conversation ?? this.conversation,
    messages: messages ?? this.messages,
    hasMore: hasMore ?? this.hasMore,
    loadingMore: loadingMore ?? this.loadingMore,
    typing: typing ?? this.typing,
  );
}

/// Ein offener Chat: lädt Nachrichten, hört auf Realtime, sendet mit
/// sofortiger Anzeige (Platzhalter bis der Server bestätigt).
@riverpod
class ChatController extends _$ChatController {
  ChatChannel? _channel;
  StreamSubscription<ChatEvent>? _sub;
  final _typingTimers = <String, Timer>{};
  DateTime? _lastTypingSent;
  final _pending = <String, _Pending>{};

  ChatRepository get _repo => ref.read(chatRepositoryProvider);

  @override
  Future<ChatState> build(String conversationId) async {
    final repo = ref.watch(chatRepositoryProvider);
    final channel = repo.open(conversationId);
    _channel = channel;
    _sub = channel.events.listen(_onEvent);
    ref.onDispose(() {
      _sub?.cancel();
      for (final t in _typingTimers.values) {
        t.cancel();
      }
      unawaited(channel.close());
    });

    final results = await Future.wait([
      repo.conversation(conversationId),
      repo.messages(conversationId),
    ]);
    final conversation = results[0] as Conversation;
    final messages = results[1] as List<ChatMessage>;
    unawaited(_markRead());
    return ChatState(
      conversation: conversation,
      messages: mergeMessages(const [], messages),
      hasMore: messages.length >= 50,
    );
  }

  ChatState? get _current => state.value;

  void _set(ChatState next) {
    if (ref.mounted) state = AsyncData(next);
  }

  Future<void> _markRead() async {
    try {
      await _repo.markRead(conversationId);
      ref.invalidate(conversationsProvider);
    } catch (_) {
      // Lesestand ist nicht kritisch
    }
  }

  Future<void> _onEvent(ChatEvent event) async {
    switch (event) {
      case MessageInserted(:final messageId):
      case MessageUpdated(:final messageId):
        final m = await _repo.message(messageId).catchError((_) => null);
        final s = _current;
        if (m == null || s == null || !ref.mounted) return;
        // Wer geschrieben hat, tippt nicht mehr
        final typing = {...s.typing}..remove(m.sender?.id);
        _set(
          s.copyWith(messages: mergeMessages(s.messages, [m]), typing: typing),
        );
        if (event is MessageInserted && !m.isMine) unawaited(_markRead());
      case ChatMetaChanged(:final messageId):
        final s = _current;
        if (s == null) return;
        if (messageId != null) {
          if (!s.messages.any((m) => m.id == messageId)) return;
          final m = await _repo.message(messageId).catchError((_) => null);
          final now = _current;
          if (m != null && now != null) {
            _set(now.copyWith(messages: mergeMessages(now.messages, [m])));
          }
          return;
        }
        await reloadConversation();
      case TypingReceived(:final signal):
        final me = ref.read(myProfilesControllerProvider).value?.main.id;
        final s = _current;
        if (s == null || signal.profileId == me) return;
        _typingTimers[signal.profileId]?.cancel();
        _typingTimers[signal.profileId] = Timer(ChatLimits.typingTimeout, () {
          final now = _current;
          if (now == null) return;
          _set(now.copyWith(typing: {...now.typing}..remove(signal.profileId)));
        });
        _set(s.copyWith(typing: {...s.typing, signal.profileId: signal.name}));
    }
  }

  Future<void> reloadConversation() async {
    try {
      final c = await _repo.conversation(conversationId);
      final s = _current;
      if (s != null) _set(s.copyWith(conversation: c));
    } on NotFoundFailure {
      // Chat gibt es nicht mehr (abgelehnt, verlassen)
      if (ref.mounted) {
        state = const AsyncError(AppFailure.notFound(), StackTrace.empty);
      }
    } catch (_) {}
  }

  Future<void> loadMore() async {
    final s = _current;
    if (s == null || !s.hasMore || s.loadingMore) return;
    final oldest = s.messages.where((m) => !m.isLocal).lastOrNull;
    if (oldest == null) return;
    _set(s.copyWith(loadingMore: true));
    try {
      final older = await _repo.messages(
        conversationId,
        before: oldest.createdAt,
      );
      final now = _current!;
      _set(
        now.copyWith(
          messages: mergeMessages(now.messages, older),
          hasMore: older.length >= 50,
          loadingMore: false,
        ),
      );
    } catch (e) {
      final now = _current;
      if (now != null) _set(now.copyWith(loadingMore: false));
      rethrow;
    }
  }

  /// Signal „schreibt…“ höchstens alle paar Sekunden.
  void typing() {
    final me = ref.read(myProfilesControllerProvider).value?.main;
    final now = clock.now();
    if (me == null ||
        (_lastTypingSent != null &&
            now.difference(_lastTypingSent!) < ChatLimits.typingThrottle)) {
      return;
    }
    _lastTypingSent = now;
    _channel?.sendTyping(TypingSignal(me.id, me.name));
  }

  Future<void> sendText(String text) {
    final body = text.trim();
    if (body.isEmpty) return Future.value();
    return _send(
      OutgoingMessage(
        clientId: newClientId(),
        type: MessageType.text,
        body: body,
      ),
    );
  }

  Future<void> sendMedia(PickedChatMedia media) => _send(
    OutgoingMessage(
      clientId: newClientId(),
      type: media.kind == ChatMediaKind.image
          ? MessageType.image
          : MessageType.video,
      mediaWidth: media.width,
      mediaHeight: media.height,
      mediaDurationMs: media.duration?.inMilliseconds,
    ),
    media: media,
  );

  Future<void> shareVideo(String videoId, {String? comment}) => _send(
    OutgoingMessage(
      clientId: newClientId(),
      type: MessageType.sharedVideo,
      sharedVideoId: videoId,
      body: comment,
    ),
  );

  Future<void> shareProduct(String productId, {String? comment}) => _send(
    OutgoingMessage(
      clientId: newClientId(),
      type: MessageType.sharedProduct,
      sharedProductId: productId,
      body: comment,
    ),
  );

  /// Fehlgeschlagene Nachricht erneut senden (gleiche clientId: kein Doppel).
  Future<void> retry(ChatMessage message) {
    final p = _pending[message.clientId];
    if (p == null) return Future.value();
    return _send(p.message, media: p.media);
  }

  /// Fehlgeschlagene Nachricht verwerfen.
  void discard(ChatMessage message) {
    _pending.remove(message.clientId);
    final s = _current;
    if (s == null) return;
    _set(
      s.copyWith(
        messages: s.messages.where((m) => m.id != message.id).toList(),
      ),
    );
  }

  Future<void> _send(OutgoingMessage out, {PickedChatMedia? media}) async {
    final me = ref.read(myProfilesControllerProvider).value?.main;
    final localId = 'local-${out.clientId}';
    _pending[out.clientId] = _Pending(out, media);
    final placeholder = ChatMessage(
      id: localId,
      conversationId: conversationId,
      clientId: out.clientId,
      type: out.type,
      body: out.body,
      mediaWidth: out.mediaWidth,
      mediaHeight: out.mediaHeight,
      createdAt: clock.now(),
      isMine: true,
      sender: me == null ? null : ChatPerson(id: me.id, name: me.name),
      state: SendState.sending,
    );
    final s = _current;
    if (s == null) return;
    _set(
      s.copyWith(
        messages: mergeMessages(
          s.messages.where((m) => m.id != localId).toList(),
          [placeholder],
        ),
      ),
    );
    try {
      var message = out;
      if (media != null) {
        final path = await _repo.uploadMedia(
          conversationId,
          media.path,
          extension: media.extension,
          contentType: media.contentType,
        );
        message = OutgoingMessage(
          clientId: out.clientId,
          type: out.type,
          mediaPath: path,
          mediaWidth: out.mediaWidth,
          mediaHeight: out.mediaHeight,
          mediaDurationMs: out.mediaDurationMs,
        );
        _pending[out.clientId] = _Pending(message, null);
      }
      final sent = await _repo.send(conversationId, message);
      _pending.remove(out.clientId);
      ref.read(analyticsProvider).capture(AnalyticsEvent.chatMessageSent, {
        'type': message.type.name,
      });
      final now = _current;
      if (now == null) return;
      _set(now.copyWith(messages: mergeMessages(now.messages, [sent])));
      // Antworten auf eine Anfrage nimmt sie an; Liste aktualisieren
      if (now.conversation.request != ChatRequest.none) {
        unawaited(reloadConversation());
      }
      ref.invalidate(conversationsProvider);
    } catch (e) {
      final now = _current;
      if (now != null) {
        _set(
          now.copyWith(
            messages: [
              for (final m in now.messages)
                m.id == localId ? m.copyWith(state: SendState.failed) : m,
            ],
          ),
        );
      }
      rethrow;
    }
  }

  Future<void> delete(ChatMessage message) async {
    await _repo.delete(message.id);
    final s = _current;
    if (s == null) return;
    _set(
      s.copyWith(
        messages: [
          for (final m in s.messages)
            m.id == message.id ? m.copyWith(deleted: true) : m,
        ],
      ),
    );
  }

  /// Gleiche Reaktion nochmal = entfernen.
  Future<void> react(ChatMessage message, String emoji) async {
    final mine = message.reactions.where((r) => r.mine).firstOrNull;
    final next = mine?.emoji == emoji ? null : emoji;
    await _repo.react(message.id, next);
    final fresh = await _repo.message(message.id);
    final s = _current;
    if (fresh != null && s != null) {
      _set(s.copyWith(messages: mergeMessages(s.messages, [fresh])));
    }
  }

  Future<void> respond({required bool accept}) async {
    await _repo.respondRequest(conversationId, accept: accept);
    ref.invalidate(conversationsProvider);
    if (accept) await reloadConversation();
  }

  Future<void> setMuted(bool muted) async {
    // „Stumm“ heißt bis auf Weiteres (ein Jahr)
    await _repo.setMuted(
      conversationId,
      muted ? clock.now().add(const Duration(days: 365)) : null,
    );
    final s = _current;
    if (s != null) {
      _set(s.copyWith(conversation: s.conversation.copyWith(muted: muted)));
    }
    ref.invalidate(conversationsProvider);
  }

  Future<void> block(String profileId) async {
    await _repo.block(profileId);
    ref.invalidate(blockedProfilesProvider);
    await reloadConversation();
    await _reloadMessages();
  }

  Future<void> unblock(String profileId) async {
    await _repo.unblock(profileId);
    ref.invalidate(blockedProfilesProvider);
    await reloadConversation();
    await _reloadMessages();
  }

  Future<void> _reloadMessages() async {
    final messages = await _repo.messages(conversationId);
    final s = _current;
    if (s != null) {
      _set(s.copyWith(messages: mergeMessages(const [], messages)));
    }
  }

  Future<void> rename(String title) async {
    await _repo.rename(conversationId, title);
    await reloadConversation();
    ref.invalidate(conversationsProvider);
  }

  Future<int> addMembers(List<String> profileIds) async {
    final n = await _repo.addMembers(conversationId, profileIds);
    await reloadConversation();
    return n;
  }

  Future<void> leave() async {
    await _repo.leave(conversationId);
    ref.invalidate(conversationsProvider);
  }

  Future<void> reportMessage(ChatMessage message, String reason) =>
      _repo.reportMessage(message.id, reason);

  Future<void> reportProfile(String profileId, String reason) =>
      _repo.reportProfile(profileId, reason);
}

class _Pending {
  const _Pending(this.message, this.media);

  final OutgoingMessage message;
  final PickedChatMedia? media;
}

/// Chats starten (aus Freundesliste, Profil, Gruppe). keepAlive, damit der
/// Aufruf nicht abbricht, wenn ein Sheet dabei geschlossen wird.
@Riverpod(keepAlive: true)
class ChatActions extends _$ChatActions {
  @override
  void build() {}

  ChatRepository get _repo => ref.read(chatRepositoryProvider);

  Future<String> startDirect(String profileId) async {
    final id = await _repo.startDirect(profileId);
    ref.invalidate(conversationsProvider);
    return id;
  }

  Future<String> createGroup(String title, List<String> profileIds) async {
    final id = await _repo.createGroup(title, profileIds);
    ref.invalidate(conversationsProvider);
    return id;
  }

  Future<String?> giftGroupChat(String groupId) => _repo.giftGroupChat(groupId);

  /// Feed-Video oder Produkt in einen Chat senden (ohne ihn zu öffnen).
  Future<void> share(
    String conversationId, {
    String? videoId,
    String? productId,
  }) async {
    await _repo.send(
      conversationId,
      OutgoingMessage(
        clientId: newClientId(),
        type: videoId != null
            ? MessageType.sharedVideo
            : MessageType.sharedProduct,
        sharedVideoId: videoId,
        sharedProductId: productId,
      ),
    );
    ref.invalidate(conversationsProvider);
  }

  Future<void> unblock(String profileId) async {
    await _repo.unblock(profileId);
    ref.invalidate(blockedProfilesProvider);
    ref.invalidate(conversationsProvider);
  }
}
