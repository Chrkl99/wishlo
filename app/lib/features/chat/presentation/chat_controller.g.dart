// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Zählt Realtime-Änderungen an meinen Chats (Liste/Badge neu laden).

@ProviderFor(chatInboxChanges)
final chatInboxChangesProvider = ChatInboxChangesProvider._();

/// Zählt Realtime-Änderungen an meinen Chats (Liste/Badge neu laden).

final class ChatInboxChangesProvider
    extends $FunctionalProvider<AsyncValue<int>, int, Stream<int>>
    with $FutureModifier<int>, $StreamProvider<int> {
  /// Zählt Realtime-Änderungen an meinen Chats (Liste/Badge neu laden).
  ChatInboxChangesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chatInboxChangesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chatInboxChangesHash();

  @$internal
  @override
  $StreamProviderElement<int> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<int> create(Ref ref) {
    return chatInboxChanges(ref);
  }
}

String _$chatInboxChangesHash() => r'9e0b8a4bb19c5bcb668f32b4c11d8c509dc992a3';

/// Alle Chats, neueste Aktivität zuerst.

@ProviderFor(conversations)
final conversationsProvider = ConversationsProvider._();

/// Alle Chats, neueste Aktivität zuerst.

final class ConversationsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Conversation>>,
          List<Conversation>,
          FutureOr<List<Conversation>>
        >
    with
        $FutureModifier<List<Conversation>>,
        $FutureProvider<List<Conversation>> {
  /// Alle Chats, neueste Aktivität zuerst.
  ConversationsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'conversationsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$conversationsHash();

  @$internal
  @override
  $FutureProviderElement<List<Conversation>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Conversation>> create(Ref ref) {
    return conversations(ref);
  }
}

String _$conversationsHash() => r'ac7941a86bf20f1e44254b42c05978c6ff1523a9';

/// Badge am Tab: Chats mit Ungelesenem (stummgeschaltete zählen nicht).

@ProviderFor(unreadChats)
final unreadChatsProvider = UnreadChatsProvider._();

/// Badge am Tab: Chats mit Ungelesenem (stummgeschaltete zählen nicht).

final class UnreadChatsProvider extends $FunctionalProvider<int, int, int>
    with $Provider<int> {
  /// Badge am Tab: Chats mit Ungelesenem (stummgeschaltete zählen nicht).
  UnreadChatsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'unreadChatsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$unreadChatsHash();

  @$internal
  @override
  $ProviderElement<int> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int create(Ref ref) {
    return unreadChats(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$unreadChatsHash() => r'5787e5a41c02b9660329e9f56c5362cd840333b0';

@ProviderFor(blockedProfiles)
final blockedProfilesProvider = BlockedProfilesProvider._();

final class BlockedProfilesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ChatPerson>>,
          List<ChatPerson>,
          FutureOr<List<ChatPerson>>
        >
    with $FutureModifier<List<ChatPerson>>, $FutureProvider<List<ChatPerson>> {
  BlockedProfilesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'blockedProfilesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$blockedProfilesHash();

  @$internal
  @override
  $FutureProviderElement<List<ChatPerson>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ChatPerson>> create(Ref ref) {
    return blockedProfiles(ref);
  }
}

String _$blockedProfilesHash() => r'0ce089198fd273debace70b7cb8c6a447438a15c';

/// Ein offener Chat: lädt Nachrichten, hört auf Realtime, sendet mit
/// sofortiger Anzeige (Platzhalter bis der Server bestätigt).

@ProviderFor(ChatController)
final chatControllerProvider = ChatControllerFamily._();

/// Ein offener Chat: lädt Nachrichten, hört auf Realtime, sendet mit
/// sofortiger Anzeige (Platzhalter bis der Server bestätigt).
final class ChatControllerProvider
    extends $AsyncNotifierProvider<ChatController, ChatState> {
  /// Ein offener Chat: lädt Nachrichten, hört auf Realtime, sendet mit
  /// sofortiger Anzeige (Platzhalter bis der Server bestätigt).
  ChatControllerProvider._({
    required ChatControllerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'chatControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$chatControllerHash();

  @override
  String toString() {
    return r'chatControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  ChatController create() => ChatController();

  @override
  bool operator ==(Object other) {
    return other is ChatControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$chatControllerHash() => r'b6eba2310ec7933d5773824d7f19a13b42407198';

/// Ein offener Chat: lädt Nachrichten, hört auf Realtime, sendet mit
/// sofortiger Anzeige (Platzhalter bis der Server bestätigt).

final class ChatControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          ChatController,
          AsyncValue<ChatState>,
          ChatState,
          FutureOr<ChatState>,
          String
        > {
  ChatControllerFamily._()
    : super(
        retry: null,
        name: r'chatControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Ein offener Chat: lädt Nachrichten, hört auf Realtime, sendet mit
  /// sofortiger Anzeige (Platzhalter bis der Server bestätigt).

  ChatControllerProvider call(String conversationId) =>
      ChatControllerProvider._(argument: conversationId, from: this);

  @override
  String toString() => r'chatControllerProvider';
}

/// Ein offener Chat: lädt Nachrichten, hört auf Realtime, sendet mit
/// sofortiger Anzeige (Platzhalter bis der Server bestätigt).

abstract class _$ChatController extends $AsyncNotifier<ChatState> {
  late final _$args = ref.$arg as String;
  String get conversationId => _$args;

  FutureOr<ChatState> build(String conversationId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<ChatState>, ChatState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ChatState>, ChatState>,
              AsyncValue<ChatState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// Chats starten (aus Freundesliste, Profil, Gruppe). keepAlive, damit der
/// Aufruf nicht abbricht, wenn ein Sheet dabei geschlossen wird.

@ProviderFor(ChatActions)
final chatActionsProvider = ChatActionsProvider._();

/// Chats starten (aus Freundesliste, Profil, Gruppe). keepAlive, damit der
/// Aufruf nicht abbricht, wenn ein Sheet dabei geschlossen wird.
final class ChatActionsProvider extends $NotifierProvider<ChatActions, void> {
  /// Chats starten (aus Freundesliste, Profil, Gruppe). keepAlive, damit der
  /// Aufruf nicht abbricht, wenn ein Sheet dabei geschlossen wird.
  ChatActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chatActionsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chatActionsHash();

  @$internal
  @override
  ChatActions create() => ChatActions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$chatActionsHash() => r'8cbadcecc550e488d648edaa885c90f2c26bfbfc';

/// Chats starten (aus Freundesliste, Profil, Gruppe). keepAlive, damit der
/// Aufruf nicht abbricht, wenn ein Sheet dabei geschlossen wird.

abstract class _$ChatActions extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
