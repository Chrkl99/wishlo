import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wishlo/features/chat/data/chat_repository.dart';
import 'package:wishlo/features/chat/domain/chat.dart';
import 'package:wishlo/features/chat/presentation/chat_controller.dart';

import '../../support/chat_fakes.dart';

void main() {
  test('Chat aus dem Backend: Gegenüber, Anfrage, letzte Nachricht', () {
    final c = Conversation.fromJson({
      'id': 'c1',
      'type': 'direct',
      'title': null,
      'created_at': '2026-12-01T10:00:00Z',
      'request': 'incoming',
      'muted': true,
      'members_count': 2,
      'partner': {
        'id': 'p-eva',
        'name': 'Eva',
        'handle': 'eva',
        'blocked': false,
        'blocked_by_me': false,
        'is_friend': false,
        'last_read_at': '2026-12-01T10:05:00Z',
      },
      'gift_group': null,
      'last_message': {
        'id': 'm1',
        'type': 'image',
        'preview': '',
        'deleted': false,
        'is_mine': false,
        'sender_name': 'Eva',
        'created_at': '2026-12-01T10:04:00Z',
      },
      'unread': 3,
    });
    expect(c.type, ChatType.direct);
    expect(c.request, ChatRequest.incoming);
    expect(c.muted, isTrue);
    expect(c.partner!.name, 'Eva');
    expect(c.partner!.lastReadAt, isNotNull);
    expect(c.lastMessage!.type, MessageType.image);
    expect(c.unread, 3);
    expect(c.activityAt, c.lastMessage!.createdAt);
    expect(c.blocked, isFalse);
  });

  test('Geschenkgruppen-Chat und Nachricht mit Karte und Reaktionen', () {
    final c = Conversation.fromJson({
      'id': 'c2',
      'type': 'gift_group',
      'created_at': '2026-12-01T10:00:00Z',
      'gift_group': {
        'id': 'g1',
        'title': 'Espresso',
        'recipient_name': 'Anna',
        'status': 'open',
      },
      'members': [
        {'id': 'p-carla', 'name': 'Carla', 'is_me': true},
      ],
    });
    expect(c.type, ChatType.giftGroup);
    expect(c.giftGroup!.recipientName, 'Anna');
    expect(c.members.single.isMe, isTrue);

    final m = ChatMessage.fromJson({
      'id': 'm1',
      'conversation_id': 'c2',
      'client_id': 'x',
      'type': 'shared_product',
      'body': 'Wie wär’s?',
      'created_at': '2026-12-01T10:00:00Z',
      'deleted': false,
      'is_mine': true,
      'sender': {'id': 'p-carla', 'name': 'Carla'},
      'shared_product': {
        'id': 'pr1',
        'title': 'Siebträger',
        'price_from_cents': 12999,
      },
      'reactions': [
        {'emoji': '🎁', 'count': 2, 'mine': true},
      ],
    });
    expect(m.type, MessageType.sharedProduct);
    expect(m.sharedProduct!.priceFromCents, 12999);
    expect(m.reactions.single.count, 2);
    expect(m.reactions.single.mine, isTrue);
  });

  test('Zusammenführen: Server ersetzt Platzhalter, keine Doppelten', () {
    final older = msg('m1', 'Hallo', at: DateTime(2026, 12, 1, 10));
    final local = ChatMessage(
      id: 'local-abc',
      conversationId: 'c-carla',
      clientId: 'abc',
      type: MessageType.text,
      body: 'Hi',
      createdAt: DateTime(2026, 12, 1, 9),
      isMine: true,
      state: SendState.sending,
    );
    var list = mergeMessages([], [older, local]);
    // Platzhalter steht unten im Chat (vorne in der Liste), auch wenn die
    // Uhr des Geräts nachgeht
    expect(list.map((m) => m.id), ['local-abc', 'm1']);

    final server = ChatMessage(
      id: 'm2',
      conversationId: 'c-carla',
      clientId: 'abc',
      type: MessageType.text,
      body: 'Hi',
      createdAt: DateTime(2026, 12, 1, 11),
      isMine: true,
    );
    list = mergeMessages(list, [server]);
    expect(list.map((m) => m.id), ['m2', 'm1']);
    list = mergeMessages(list, [server]);
    expect(list.length, 2);
  });

  test('Lesebestätigung: neueste gelesene eigene Nachricht', () {
    final mine1 = msg('m1', 'eins', sender: me, at: DateTime(2026, 12, 1, 10));
    final mine2 = msg('m2', 'zwei', sender: me, at: DateTime(2026, 12, 1, 11));
    final members = [
      me,
      ChatPerson(
        id: 'p-carla',
        name: 'Carla',
        lastReadAt: DateTime(2026, 12, 1, 10, 30),
      ),
      ChatPerson(
        id: 'p-david',
        name: 'David',
        lastReadAt: DateTime(2026, 12, 1, 9),
      ),
    ];
    expect(readCount(mine1, members), 1);
    expect(readCount(mine2, members), 0);
    expect(lastReadOwnMessageId([mine2, mine1], members), 'm1');
    expect(lastReadOwnMessageId([mine2], members), isNull);
  });

  test('Löschen nur in der ersten Stunde und nur eigene', () {
    final at = DateTime(2026, 12, 1, 10);
    final mine = msg('m1', 'x', sender: me, at: at);
    final other = msg('m2', 'y', at: at);
    expect(mine.canDelete(at.add(const Duration(minutes: 59))), isTrue);
    expect(mine.canDelete(at.add(const Duration(minutes: 61))), isFalse);
    expect(other.canDelete(at), isFalse);
    expect(mine.copyWith(deleted: true).canDelete(at), isFalse);
  });

  test('Gelöscht: Inhalt und Reaktionen weg', () {
    final m = msg('m1', 'geheim', reactions: const [MessageReaction('❤️', 1)]);
    final d = m.copyWith(deleted: true);
    expect(d.body, isNull);
    expect(d.reactions, isEmpty);
  });

  test('Eigene Anfrage: höchstens drei Nachrichten bis zur Antwort', () {
    final state = ChatState(
      conversation: directChat(request: ChatRequest.outgoing),
      messages: [
        msg('m1', 'a', sender: me),
        msg('m2', 'b', sender: me),
      ],
    );
    expect(state.canWrite, isTrue);
    final full = state.copyWith(
      messages: [
        ...state.messages,
        msg('m3', 'c', sender: me),
      ],
    );
    expect(full.canWrite, isFalse);
    expect(
      ChatState(conversation: directChat(blockedByMe: true)).canWrite,
      isFalse,
    );
  });

  test('client_id ist eine UUID v4', () {
    final id = newClientId(Random(1));
    expect(
      RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      ).hasMatch(id),
      isTrue,
    );
    expect(newClientId(), isNot(newClientId()));
  });
}
