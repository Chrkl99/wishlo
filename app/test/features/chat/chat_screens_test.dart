import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlo/core/errors/app_failure.dart';
import 'package:wishlo/features/chat/data/chat_media_picker.dart';
import 'package:wishlo/features/chat/domain/chat.dart';
import 'package:wishlo/features/profile/domain/profile.dart';
import 'package:wishlo/features/profile/domain/friend.dart';

import '../../support/chat_fakes.dart';
import '../../support/fakes.dart';
import '../../support/feed_fakes.dart';
import '../../support/group_fakes.dart';

Future<void> openChats(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('nav-chats')));
  await tester.pumpAndSettle();
}

Future<void> openChat(WidgetTester tester, String id) async {
  await openChats(tester);
  await tester.tap(find.byKey(Key('chat-tile-$id')));
  await tester.pumpAndSettle();
}

Future<void> longPress(WidgetTester tester, String messageId) async {
  await tester.longPress(find.byKey(Key('msg-$messageId')));
  await tester.pumpAndSettle();
}

Future<void> menu(WidgetTester tester, String item) async {
  await tester.tap(find.byKey(const Key('chat-menu')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key(item)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Chatliste: Anfragen oben, Vorschau, Badge am Tab', (
    tester,
  ) async {
    final chats = FakeChatRepository(
      conversations: [
        directChat(
          unread: 2,
          last: LastMessage(type: MessageType.image, createdAt: t0),
        ),
        directChat(
          id: 'c-eva',
          partner: const ChatPerson(id: 'p-eva', name: 'Eva'),
          request: ChatRequest.incoming,
          last: LastMessage(
            type: MessageType.text,
            preview: 'Hi!',
            createdAt: t0,
          ),
        ),
        groupChat(
          last: LastMessage(
            type: MessageType.text,
            preview: 'Wer zieht wen?',
            senderName: 'David',
            createdAt: t0,
          ),
        ),
      ],
    );
    await pumpWishlo(tester, chats: chats);

    // Badge: ein Chat mit Ungelesenem
    expect(
      find.descendant(
        of: find.byKey(const Key('nav-chats')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
    await openChats(tester);
    expect(find.text('Nachrichtenanfragen'), findsOneWidget);
    expect(find.text('Anfrage · Hi!'), findsOneWidget);
    expect(find.text('📷 Foto'), findsOneWidget);
    expect(find.text('David: Wer zieht wen?'), findsOneWidget);
    expect(find.text('Wichteln'), findsOneWidget);
  });

  testWidgets('Kinderprofil: kein Chat', (tester) async {
    await pumpWishlo(
      tester,
      prefs: {'active_profile_id': 'p-ben'},
      profiles: FakeProfileRepository(
        MyProfiles(main: mainProfile(), children: [childProfile()]),
      ),
      chats: FakeChatRepository(conversations: [directChat()]),
    );
    await openChats(tester);
    expect(
      find.textContaining('Kinderprofile haben keinen Chat'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('chat-tile-c-carla')), findsNothing);
    expect(find.byKey(const Key('chat-new')), findsNothing);
  });

  testWidgets('Schreiben, Tipp-Signal, Antwort live, Lesebestätigung', (
    tester,
  ) async {
    final chats = FakeChatRepository(
      conversations: [
        directChat(partnerRead: DateTime.now().add(const Duration(hours: 1))),
      ],
      messages: {
        'c-carla': [msg('m1', 'Hast du Samstag Zeit?')],
      },
    );
    await pumpWishlo(tester, chats: chats);
    await openChat(tester, 'c-carla');

    expect(find.text('Hast du Samstag Zeit?'), findsOneWidget);
    expect(chats.read, contains('c-carla'));

    await tester.enterText(find.byKey(const Key('chat-input')), 'Ja, gern!');
    await tester.pump();
    expect(chats.channels['c-carla']!.typingSent.single.name, 'Anna');
    await tester.tap(find.byKey(const Key('chat-send')));
    await tester.pumpAndSettle();

    expect(find.text('Ja, gern!'), findsOneWidget);
    expect(chats.sent.single.$2.body, 'Ja, gern!');
    expect(chats.sent.single.$2.clientId, isNotNull);
    // Carla hat nach meiner Nachricht gelesen
    expect(find.byKey(const Key('chat-read')), findsOneWidget);

    chats.channels['c-carla']!.controller.add(
      const TypingReceived(TypingSignal('p-carla', 'Carla')),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Carla schreibt …'), findsOneWidget);

    chats.receive(msg('m9', 'Super, bis dann', at: DateTime.now()));
    await tester.pumpAndSettle();
    expect(find.text('Super, bis dann'), findsOneWidget);
    // Wer schreibt, tippt nicht mehr
    expect(find.text('Carla schreibt …'), findsNothing);
  });

  testWidgets('Senden fehlgeschlagen: erneut senden', (tester) async {
    final chats = FakeChatRepository(conversations: [directChat()])
      ..failSend = const AppFailure.network();
    await pumpWishlo(tester, chats: chats);
    await openChat(tester, 'c-carla');

    await tester.enterText(find.byKey(const Key('chat-input')), 'Hallo?');
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat-send')));
    await tester.pumpAndSettle();
    expect(
      find.text('Nicht gesendet – tippen zum Wiederholen'),
      findsOneWidget,
    );

    chats.failSend = null;
    await tester.tap(find.text('Hallo?'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('msg-retry')));
    await tester.pumpAndSettle();
    expect(find.text('Nicht gesendet – tippen zum Wiederholen'), findsNothing);
    expect(chats.sent.single.$2.body, 'Hallo?');
  });

  testWidgets('Reagieren, löschen, melden', (tester) async {
    final now = DateTime.now();
    final chats = FakeChatRepository(
      conversations: [directChat()],
      messages: {
        'c-carla': [
          msg('m1', 'Von Carla', at: now.subtract(const Duration(minutes: 5))),
          msg(
            'm2',
            'Von mir',
            sender: me,
            at: now.subtract(const Duration(minutes: 2)),
          ),
        ],
      },
    );
    await pumpWishlo(tester, chats: chats);
    await openChat(tester, 'c-carla');

    await longPress(tester, 'm1');
    expect(find.byKey(const Key('msg-delete')), findsNothing);
    await tester.tap(find.byKey(const Key('react-🎁')));
    await tester.pumpAndSettle();
    expect(chats.reactions.single, ('m1', '🎁'));
    expect(find.byKey(const Key('reaction-m1-🎁')), findsOneWidget);

    await longPress(tester, 'm1');
    await tester.tap(find.byKey(const Key('msg-report')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('report-spam')));
    await tester.pumpAndSettle();
    expect(chats.reports.single, 'message:m1:spam');

    await longPress(tester, 'm2');
    await tester.tap(find.byKey(const Key('msg-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-ok')));
    await tester.pumpAndSettle();
    expect(find.text('Von mir'), findsNothing);
    expect(find.text('Diese Nachricht wurde gelöscht.'), findsOneWidget);
  });

  testWidgets('Löschen zu spät: Hinweis', (tester) async {
    final chats = FakeChatRepository(
      conversations: [directChat()],
      messages: {
        'c-carla': [msg('m2', 'Von mir', sender: me, at: DateTime.now())],
      },
    )..failDelete = const AppFailure.conflict('too_late');
    await pumpWishlo(tester, chats: chats);
    await openChat(tester, 'c-carla');
    await longPress(tester, 'm2');
    await tester.tap(find.byKey(const Key('msg-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-ok')));
    await tester.pumpAndSettle();
    expect(find.textContaining('nur in der ersten Stunde'), findsOneWidget);
  });

  testWidgets('Anfrage annehmen öffnet das Schreibfeld', (tester) async {
    final chats = FakeChatRepository(
      conversations: [
        directChat(
          id: 'c-eva',
          partner: const ChatPerson(id: 'p-eva', name: 'Eva'),
          request: ChatRequest.incoming,
        ),
      ],
      messages: {
        'c-eva': [msg('m1', 'Hallo, kennen wir uns?', conversationId: 'c-eva')],
      },
    );
    await pumpWishlo(tester, chats: chats);
    await openChat(tester, 'c-eva');

    expect(find.byKey(const Key('chat-request-incoming')), findsOneWidget);
    expect(find.byKey(const Key('chat-input')), findsNothing);
    await tester.tap(find.byKey(const Key('chat-accept')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('chat-request-incoming')), findsNothing);
    expect(find.byKey(const Key('chat-input')), findsOneWidget);
  });

  testWidgets('Anfrage ablehnen entfernt den Chat', (tester) async {
    final chats = FakeChatRepository(
      conversations: [
        directChat(
          id: 'c-eva',
          partner: const ChatPerson(id: 'p-eva', name: 'Eva'),
          request: ChatRequest.incoming,
        ),
      ],
    );
    await pumpWishlo(tester, chats: chats);
    await openChat(tester, 'c-eva');
    await tester.tap(find.byKey(const Key('chat-decline')));
    await tester.pumpAndSettle();
    expect(chats.chats, isEmpty);
    expect(find.byKey(const Key('chat-tile-c-eva')), findsNothing);
  });

  testWidgets('Blockieren sperrt das Schreiben, aufheben gibt es frei', (
    tester,
  ) async {
    final chats = FakeChatRepository(conversations: [directChat()]);
    await pumpWishlo(tester, chats: chats);
    await openChat(tester, 'c-carla');

    await menu(tester, 'chat-block');
    expect(find.textContaining('Carla blockieren?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-ok')));
    await tester.pumpAndSettle();
    expect(chats.blockedIds, {'p-carla'});
    expect(find.byKey(const Key('chat-blocked')), findsOneWidget);
    expect(find.byKey(const Key('chat-input')), findsNothing);

    await tester.tap(find.byKey(const Key('chat-unblock')));
    await tester.pumpAndSettle();
    expect(chats.blockedIds, isEmpty);
    expect(find.byKey(const Key('chat-input')), findsOneWidget);
  });

  testWidgets('Eigene Anfrage: Hinweis mit verbleibenden Nachrichten', (
    tester,
  ) async {
    final chats = FakeChatRepository(
      conversations: [
        directChat(
          id: 'c-eva',
          partner: const ChatPerson(id: 'p-eva', name: 'Eva'),
          request: ChatRequest.outgoing,
        ),
      ],
      messages: {
        'c-eva': [msg('m1', 'Hallo Eva', conversationId: 'c-eva', sender: me)],
      },
    );
    await pumpWishlo(tester, chats: chats);
    await openChat(tester, 'c-eva');
    expect(find.textContaining('noch 2 Nachrichten'), findsOneWidget);
  });

  testWidgets('Geschenkgruppen-Chat: Geheim-Hinweis und Weg zur Gruppe', (
    tester,
  ) async {
    final chats = FakeChatRepository(conversations: [giftChat()]);
    await pumpWishlo(
      tester,
      chats: chats,
      groups: FakeGiftGroupRepository(groups: [giftGroup()]),
    );
    await openChat(tester, 'c-gift');
    expect(find.text('Geheim: David sieht diesen Chat nicht.'), findsOneWidget);
    await menu(tester, 'chat-open-group');
    expect(find.byKey(const Key('group-chat')), findsOneWidget);
  });

  testWidgets('Gruppe: Chat-Knopf öffnet den Chat der Gruppe', (tester) async {
    final chats = FakeChatRepository(conversations: [giftChat()]);
    await pumpWishlo(
      tester,
      chats: chats,
      groups: FakeGiftGroupRepository(groups: [giftGroup()]),
    );
    await tester.tap(find.byKey(const Key('nav-groups')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Espressomaschine').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('group-chat')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('chat-gift-banner')), findsOneWidget);
  });

  testWidgets('Neuer Chat: eine Person oder eine Gruppe', (tester) async {
    final chats = FakeChatRepository();
    await pumpWishlo(
      tester,
      chats: chats,
      friends: FakeFriendsRepository(
        people: const [
          FriendSummary(
            profileId: 'p-carla',
            name: 'Carla',
            relation: FriendRelation.friend,
          ),
          FriendSummary(
            profileId: 'p-david',
            name: 'David',
            relation: FriendRelation.friend,
          ),
          FriendSummary(
            profileId: 'p-eva',
            name: 'Eva',
            relation: FriendRelation.incoming,
          ),
        ],
      ),
    );
    await openChats(tester);
    await tester.tap(find.byKey(const Key('chat-new')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('chat-pick-p-eva')), findsNothing);

    await tester.tap(find.byKey(const Key('chat-pick-p-carla')));
    await tester.tap(find.byKey(const Key('chat-pick-p-david')));
    await tester.pump();
    // Gruppe braucht einen Namen
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('chat-new-go')))
          .onPressed,
      isNull,
    );
    await tester.enterText(find.byKey(const Key('chat-group-title')), 'Party');
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat-new-go')));
    await tester.pumpAndSettle();

    expect(chats.chats.single.title, 'Party');
    expect(find.byKey(const Key('chat-input')), findsOneWidget);
  });

  testWidgets('Produktkarte mit Preis, Foto anhängen', (tester) async {
    final chats = FakeChatRepository(
      conversations: [directChat()],
      messages: {
        'c-carla': [
          msg(
            'm1',
            '',
            type: MessageType.sharedProduct,
            product: const SharedProduct(
              id: 'pr1',
              title: 'Siebträger',
              priceFromCents: 12999,
            ),
          ),
        ],
      },
    );
    final picker = FakeChatMediaPicker(
      result: const PickedChatMedia(
        kind: ChatMediaKind.image,
        path: '/tmp/foto.jpg',
        extension: 'jpg',
        contentType: 'image/jpeg',
        sizeBytes: 1000,
        width: 800,
        height: 600,
      ),
    );
    await pumpWishlo(tester, chats: chats, chatMedia: picker);
    await openChat(tester, 'c-carla');

    expect(find.text('Siebträger'), findsOneWidget);
    expect(find.textContaining(RegExp(r'ab 129,99')), findsOneWidget);
    expect(find.byKey(const Key('shared-product-pr1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('chat-attach')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('attach-photo')));
    await tester.pumpAndSettle();
    expect(chats.uploads.single, '/tmp/foto.jpg');
    final sent = chats.sent.single.$2;
    expect(sent.type, MessageType.image);
    expect(sent.mediaPath, 'c-carla/upload.jpg');
    expect(sent.mediaWidth, 800);
  });

  testWidgets('Zu langes Video wird vor dem Hochladen abgefangen', (
    tester,
  ) async {
    final chats = FakeChatRepository(conversations: [directChat()]);
    final picker = FakeChatMediaPicker(
      result: const PickedChatMedia(
        kind: ChatMediaKind.video,
        path: '/tmp/lang.mp4',
        extension: 'mp4',
        contentType: 'video/mp4',
        sizeBytes: 1000,
        duration: Duration(minutes: 3),
      ),
    );
    await pumpWishlo(tester, chats: chats, chatMedia: picker);
    await openChat(tester, 'c-carla');
    await tester.tap(find.byKey(const Key('chat-attach')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('attach-video')));
    await tester.pumpAndSettle();
    expect(find.textContaining('länger als 2 Minuten'), findsOneWidget);
    expect(chats.uploads, isEmpty);
  });

  testWidgets('Einstellungen über das Zahnrad, Blockierte freigeben', (
    tester,
  ) async {
    final chats = FakeChatRepository()..blockedIds.add('p-eva');
    await pumpWishlo(tester, chats: chats);
    await tester.tap(find.byKey(const Key('nav-profile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-blocked')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('blocked-p-eva')), findsOneWidget);
    await tester.tap(find.byKey(const Key('unblock-p-eva')));
    await tester.pumpAndSettle();
    expect(find.text('Du hast niemanden blockiert.'), findsOneWidget);
  });

  testWidgets('Englisch: Chat-Texte übersetzt', (tester) async {
    await pumpWishlo(
      tester,
      locale: const Locale('en'),
      chats: FakeChatRepository(conversations: [groupChat()]),
    );
    await openChat(tester, 'c-group');
    expect(find.text('3 people'), findsOneWidget);
    expect(find.text('No messages yet. Say hello!'), findsOneWidget);
  });

  testWidgets('Feed-Video in einen Chat senden', (tester) async {
    final chats = FakeChatRepository(conversations: [directChat(), giftChat()]);
    await pumpWishlo(
      tester,
      chats: chats,
      feed: FakeFeedRepository(forYou: [feedItem('v1')]),
    );
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('v1')),
        matching: find.byKey(const Key('action-share')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('share-to-chat')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('share-chat-c-gift')));
    await tester.pumpAndSettle();

    final (conv, sent) = chats.sent.single;
    expect(conv, 'c-gift');
    expect(sent.type, MessageType.sharedVideo);
    expect(sent.sharedVideoId, 'v1');
    expect(find.text('An Espressomaschine gesendet'), findsOneWidget);
  });
}
