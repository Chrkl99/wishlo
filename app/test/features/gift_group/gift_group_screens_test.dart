import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlo/features/gift_group/domain/gift_group.dart';
import 'package:wishlo/features/profile/domain/friend.dart';
import 'package:wishlo/features/wishlist/domain/wish.dart';

import '../../support/fakes.dart';
import '../../support/group_fakes.dart';
import '../../support/prices_fakes.dart';
import '../../support/wishlist_fakes.dart';
import '../wishlist/shared_list_test.dart' show mockShareSheet;

Future<void> go(WidgetTester tester, String location) async {
  GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
  await tester.pumpAndSettle();
}

Future<void> tapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  if (finder.evaluate().isEmpty) {
    await tester.dragUntilVisible(
      finder,
      find.byType(ListView).last,
      const Offset(0, -300),
    );
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Text ohne geschützte Leerzeichen (vor "€").
Finder textMatching(String pattern) => find.byWidgetPredicate(
  (w) =>
      w is Text &&
      RegExp(pattern).hasMatch((w.data ?? '').replaceAll(' ', ' ')),
);

void main() {
  testWidgets('Tab Gruppen: Hinweise und Gruppen, Tippen öffnet die Gruppe', (
    tester,
  ) async {
    final groups = FakeGiftGroupRepository(
      groups: [
        giftGroup(collected: 3000),
        giftGroup(id: 'g-old', status: GroupStatus.completed, title: 'Buch'),
      ],
      notices: [
        GroupNotice(
          id: 'n1',
          kind: 'group_nudge',
          groupId: 'g-1',
          title: 'Espressomaschine',
          by: 'Carla',
          createdAt: DateTime.now(),
        ),
      ],
    );
    await pumpWishlo(tester, groups: groups);
    await tester.tap(find.byKey(const Key('nav-groups')));
    await tester.pumpAndSettle();

    expect(
      find.text('Carla erinnert dich an deinen Anteil für „Espressomaschine“.'),
      findsOneWidget,
    );
    expect(find.text('Laufend'), findsOneWidget);
    expect(find.text('Abgeschlossen'), findsOneWidget);
    expect(find.byKey(const Key('group-card-g-old')), findsOneWidget);

    await tester.tap(find.byKey(const Key('notices-read')));
    await tester.pumpAndSettle();
    expect(groups.calls, contains('read'));
    expect(find.byKey(const Key('notice-n1')), findsNothing);

    await tester.tap(find.byKey(const Key('group-card-g-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('group-my-share')), findsOneWidget);
    expect(find.text('Für David'), findsOneWidget);
  });

  testWidgets('Keine Gruppen: Hinweis, wie man eine startet', (tester) async {
    await pumpWishlo(tester);
    await tester.tap(find.byKey(const Key('nav-groups')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Noch keine Geschenkgruppe'), findsOneWidget);
  });

  testWidgets('Gruppe für einen Wunsch starten (Liste per Link)', (
    tester,
  ) async {
    const token = 'token-ben-0123456789abcdef0123456789';
    final wishes = FakeWishlistRepository(
      items: {
        'l-ben': [
          wish('b1', title: 'Fernglas', price: 2298, status: WishStatus.free),
        ],
      },
    );
    wishes.sharedLists[token] = const SharedWishlist(
      listId: 'l-ben',
      ownerName: 'Ben',
      isChild: true,
      canReserve: true,
      items: [],
    );
    final groups = FakeGiftGroupRepository();
    await pumpWishlo(tester, wishes: wishes, groups: groups);
    await go(tester, '/l/$token');

    await tester.tap(find.byKey(const Key('wish-i-b1')));
    await tester.pumpAndSettle();
    await tapKey(tester, 'wish-start-group');

    // Preis ist vorausgefüllt, Ziel inkl. Auszahlungskosten
    expect(find.text('22,98'), findsOneWidget);
    expect(find.byKey(const Key('start-group-quote')), findsOneWidget);
    expect(textMatching(r'^25,15 €$'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('start-group-buffer')), '5');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(textMatching(r'^5,00 €$'), findsOneWidget);

    await tapKey(tester, 'start-group-create');
    final input = groups.started.single;
    expect(input.itemId, 'i-b1');
    expect(input.shareToken, token);
    expect(input.giftCents, 2298);
    expect(input.bufferCents, 500);
    expect(
      find.text('Gruppe gestartet. Lade jetzt andere ein.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('group-organizer')), findsOneWidget);
  });

  testWidgets('Ungültiger Betrag wird nicht abgeschickt', (tester) async {
    const token = 'token-ben-0123456789abcdef0123456789';
    final wishes = FakeWishlistRepository(
      items: {
        'l-ben': [wish('b1', price: null, status: WishStatus.free)],
      },
    );
    wishes.sharedLists[token] = const SharedWishlist(
      listId: 'l-ben',
      ownerName: 'Ben',
      isChild: true,
      canReserve: true,
      items: [],
    );
    final groups = FakeGiftGroupRepository();
    await pumpWishlo(tester, wishes: wishes, groups: groups);
    await go(tester, '/l/$token');
    await tester.tap(find.byKey(const Key('wish-i-b1')));
    await tester.pumpAndSettle();
    await tapKey(tester, 'wish-start-group');
    await tapKey(tester, 'start-group-create');
    expect(groups.started, isEmpty);
    expect(
      find.text('Bitte gib einen Betrag ein, z. B. 49,99.'),
      findsOneWidget,
    );
  });

  testWidgets('Wunsch mit Gruppe: Fortschritt und mitmachen', (tester) async {
    const token = 'token-ben-0123456789abcdef0123456789';
    final wishes = FakeWishlistRepository(
      items: {
        'l-ben': [
          Wish(
            itemId: 'i-b1',
            productId: 'prod-b1',
            title: 'Fernglas',
            createdAt: DateTime(2026, 12),
            status: WishStatus.group,
            group: const WishGroup(
              id: 'g-ben',
              collectedCents: 1257,
              targetCents: 2515,
            ),
          ),
        ],
      },
    );
    wishes.sharedLists[token] = const SharedWishlist(
      listId: 'l-ben',
      ownerName: 'Ben',
      isChild: true,
      canReserve: true,
      items: [],
    );
    final groups = FakeGiftGroupRepository();
    await pumpWishlo(tester, wishes: wishes, groups: groups);
    await go(tester, '/l/$token');
    expect(find.text('Gruppe sammelt'), findsOneWidget);

    await tester.tap(find.byKey(const Key('wish-i-b1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('wish-start-group')), findsNothing);
    expect(textMatching(r'^12,57 € von 25,15 €$'), findsOneWidget);

    await tapKey(tester, 'wish-group-open');
    expect(groups.joined, ['g-ben']);
    expect(find.byKey(const Key('group-my-share')), findsOneWidget);
  });

  testWidgets('Anteil bezahlen: Gebühr getrennt, Stripe öffnet sich', (
    tester,
  ) async {
    final links = FakeLinkOpener();
    final payments = FakePaymentsRepository();
    final groups = FakeGiftGroupRepository(groups: [giftGroup()]);
    await pumpWishlo(tester, groups: groups, payments: payments, links: links);
    await go(tester, '/groups/g-1');

    await tapKey(tester, 'group-pay');
    expect(find.byKey(const Key('pay-breakdown')), findsOneWidget);
    expect(find.text('Servicegebühr'), findsOneWidget);
    // Karte: Anteil 61,21 € + 1,17 € = 62,38 €
    expect(textMatching(r'^62,38 €$'), findsOneWidget);

    await tapKey(tester, 'pay-method-sepa_debit');
    expect(textMatching(r'^61,56 €$'), findsOneWidget);

    await tapKey(tester, 'pay-continue');
    expect(payments.checkouts.single, ('g-1', PayMethod.sepaDebit));
    expect(links.uris.single.toString(), 'https://checkout.stripe.test/cs_g-1');
    expect(find.textContaining('Zahlung geöffnet'), findsOneWidget);
  });

  testWidgets('Fortschritt aktualisiert sich live', (tester) async {
    final groups = FakeGiftGroupRepository(groups: [giftGroup()]);
    await pumpWishlo(tester, groups: groups);
    await go(tester, '/groups/g-1');
    expect(textMatching(r'^0,00 € von 122,41 €$'), findsOneWidget);
    expect(find.text('0 von 2 haben bezahlt'), findsOneWidget);

    final g = giftGroup(
      collected: 6120,
      members: [
        member('m-anna', 'Anna', share: 6121, me: true, organizer: true),
        member('m-carla', 'Carla', share: 6120, paid: true),
      ],
    );
    groups.emit(g);
    await tester.pumpAndSettle();
    expect(textMatching(r'^61,20 € von 122,41 €$'), findsOneWidget);
    expect(find.text('1 von 2 haben bezahlt'), findsOneWidget);
  });

  testWidgets('Bezahlt und Lastschrift: kein Bezahlen-Knopf', (tester) async {
    final groups = FakeGiftGroupRepository(
      groups: [
        giftGroup(myPaid: true, myRefunded: 65),
        giftGroup(id: 'g-2', myProcessing: true),
      ],
    );
    await pumpWishlo(tester, groups: groups);
    await go(tester, '/groups/g-1');
    expect(find.byKey(const Key('group-pay')), findsNothing);
    expect(find.byKey(const Key('group-my-paid')), findsOneWidget);
    expect(textMatching(r'^0,65 € an dich erstattet$'), findsOneWidget);

    await go(tester, '/groups/g-2');
    expect(find.byKey(const Key('group-my-processing')), findsOneWidget);
  });

  testWidgets('Organisator: erinnern, Ziel senken, Auszahlungskonto', (
    tester,
  ) async {
    final links = FakeLinkOpener();
    final groups = FakeGiftGroupRepository(groups: [giftGroup(collected: 6152)])
      ..nudgeResult = 1;
    await pumpWishlo(tester, groups: groups, links: links);
    await go(tester, '/groups/g-1');

    await tapKey(tester, 'group-nudge');
    expect(groups.calls, contains('nudge:g-1'));
    expect(find.text('1 Person erinnert.'), findsOneWidget);

    await tapKey(tester, 'group-connect');
    expect(links.uris.single.host, 'connect.stripe.test');

    await tester.tap(find.byKey(const Key('group-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ziel und Frist ändern'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('group-edit-gift')), '59,10');
    await tapKey(tester, 'group-edit-save');
    expect(groups.calls, contains('update:g-1:5910:0'));
    expect(find.byKey(const Key('group-banner')), findsOneWidget);
    expect(
      find.text('Ziel erreicht! Anna kann jetzt auszahlen und kaufen.'),
      findsOneWidget,
    );
  });

  testWidgets('Auszahlen mit Puffer-Frage, dann Beleg hochladen', (
    tester,
  ) async {
    final payments = FakePaymentsRepository();
    final receipts = FakeReceiptPicker();
    final links = FakeLinkOpener();
    final groups = FakeGiftGroupRepository(
      groups: [
        giftGroup(
          status: GroupStatus.funded,
          bufferCents: 1000,
          collected: 13310,
          payoutAccount: PayoutAccountStatus.verified,
        ),
      ],
    );
    await pumpWishlo(
      tester,
      groups: groups,
      payments: payments,
      receipts: receipts,
      links: links,
    );
    await go(tester, '/groups/g-1');
    expect(find.byKey(const Key('group-connect')), findsNothing);

    await tapKey(tester, 'group-payout');
    expect(find.text('Was passiert mit dem Puffer?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('payout-refund-buffer')));
    await tester.pumpAndSettle();
    expect(payments.payouts.single, ('g-1', false));

    // Backend meldet: ausgezahlt
    groups.emit(
      giftGroup(
        status: GroupStatus.paidOut,
        payoutStatus: 'paid',
        payoutAccount: PayoutAccountStatus.verified,
      ),
    );
    await tester.pumpAndSettle();
    await tapKey(tester, 'group-receipt');
    await tester.tap(find.byKey(const Key('receipt-gallery')));
    await tester.pumpAndSettle();
    expect(receipts.requests, [false]);
    expect(groups.calls, contains('receipt:g-1:jpg:3'));
    expect(find.text('Das Geschenk ist gekauft.'), findsOneWidget);

    await tapKey(tester, 'group-receipt-show');
    expect(links.uris.last.path, '/receipts/g-1/beleg.jpg');
  });

  testWidgets('Freie Aufteilung muss das Ziel ergeben', (tester) async {
    final groups = FakeGiftGroupRepository(groups: [giftGroup()]);
    await pumpWishlo(tester, groups: groups);
    await go(tester, '/groups/g-1');
    await tester.tap(find.byKey(const Key('group-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aufteilung'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Frei festlegen'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('group-split-m-anna')), '100');
    await tester.enterText(find.byKey(const Key('group-split-m-carla')), '20');
    await tapKey(tester, 'group-split-save');
    expect(groups.calls.where((c) => c.startsWith('split')), isEmpty);
    expect(
      find.text('Die Anteile müssen zusammen genau das Ziel ergeben.'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const Key('group-split-m-carla')),
      '22,41',
    );
    await tapKey(tester, 'group-split-save');
    expect(groups.calls, contains('split:g-1:custom'));
    expect(groups.lastShares, {'m-anna': 10000, 'm-carla': 2241});
  });

  testWidgets('Organisator übergeben und Gruppe abbrechen', (tester) async {
    final groups = FakeGiftGroupRepository(groups: [giftGroup()]);
    await pumpWishlo(tester, groups: groups);
    await go(tester, '/groups/g-1');

    await tapKey(tester, 'group-member-menu-m-carla');
    await tester.tap(find.byKey(const Key('group-transfer')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Carla wird Organisator'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-ok')));
    await tester.pumpAndSettle();
    expect(groups.calls, contains('transfer:g-1:m-carla'));
    expect(find.byKey(const Key('group-organizer')), findsNothing);

    // Als Mitglied: verlassen statt abbrechen
    await tester.tap(find.byKey(const Key('group-menu')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('group-menu-cancel')), findsNothing);
    expect(find.byKey(const Key('group-menu-leave')), findsOneWidget);
  });

  testWidgets('Abbrechen mit Rückfrage', (tester) async {
    final groups = FakeGiftGroupRepository(
      groups: [giftGroup(collected: 5000)],
    );
    await pumpWishlo(tester, groups: groups);
    await go(tester, '/groups/g-1');
    await tester.tap(find.byKey(const Key('group-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('group-menu-cancel')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-ok')));
    await tester.pumpAndSettle();
    expect(groups.calls, contains('cancel:g-1'));
    expect(
      find.text('Gruppe abgebrochen. Das Geld wird erstattet.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('group-pay')), findsNothing);
  });

  testWidgets('Einladen: Link teilen und Freunde hinzufügen', (tester) async {
    final sent = mockShareSheet(tester);
    final friends = FakeFriendsRepository(
      people: const [
        FriendSummary(
          profileId: 'p-eva',
          name: 'Eva',
          relation: FriendRelation.friend,
        ),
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
      ],
    );
    final groups = FakeGiftGroupRepository(
      groups: [
        giftGroup(
          members: [
            member('anna', 'Anna', share: 6153, me: true, organizer: true),
            member('carla', 'Carla', share: 6152),
          ],
        ),
      ],
    );
    await pumpWishlo(tester, groups: groups, friends: friends);
    await go(tester, '/groups/g-1');

    await tapKey(tester, 'group-invite-link');
    expect((sent.single! as Map)['text'], contains('/g/$inviteToken'));
    expect(
      find.text(
        'Schick den Link nicht an David – es soll eine Überraschung bleiben.',
      ),
      findsOneWidget,
    );

    await tapKey(tester, 'group-add-friends');
    // Carla ist schon dabei, David ist der Beschenkte
    expect(find.byKey(const Key('group-friend-p-carla')), findsNothing);
    expect(find.byKey(const Key('group-friend-p-david')), findsNothing);
    await tester.tap(find.byKey(const Key('group-friend-p-eva')));
    await tester.pumpAndSettle();
    await tapKey(tester, 'group-friends-add');
    expect(groups.added.single, ['p-eva']);
    expect(find.text('1 Person hinzugefügt.'), findsOneWidget);
  });

  group('Einladungslink', () {
    GroupInvite invite({bool member = false, GroupStatus? status}) =>
        GroupInvite(
          groupId: 'g-ben',
          status: status ?? GroupStatus.open,
          recipientName: 'Ben',
          recipientIsChild: true,
          productTitle: 'Fernglas',
          targetCents: 2515,
          collectedCents: 1257,
          organizerName: 'David',
          membersCount: 2,
          isMember: member,
        );

    testWidgets('ohne Konto: anmelden, danach beitreten', (tester) async {
      final auth = FakeAuthRepository();
      final groups = FakeGiftGroupRepository(invites: {inviteToken: invite()});
      await pumpWishlo(tester, auth: auth, groups: groups);
      await go(tester, '/g/$inviteToken');
      expect(find.byKey(const Key('login-group-invite')), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('login-email')),
        'oma@example.com',
      );
      await tester.tap(find.byKey(const Key('login-send-code')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('verify-code')),
        FakeAuthRepository.validCode,
      );
      await tester.pumpAndSettle();

      expect(
        find.text('David sammelt für ein Geschenk für Ben.'),
        findsOneWidget,
      );
      expect(find.text('2 Personen sind dabei'), findsOneWidget);
      await tapKey(tester, 'join-group');
      expect(groups.joined, ['g-ben']);
      expect(find.byKey(const Key('group-my-share')), findsOneWidget);
    });

    testWidgets('schon dabei, beendet oder ungültig', (tester) async {
      final groups = FakeGiftGroupRepository(
        invites: {
          inviteToken: invite(member: true),
          'closed-0123456789abcdef0123456789': invite(
            status: GroupStatus.refunded,
          ),
        },
      );
      await pumpWishlo(tester, groups: groups);
      await go(tester, '/g/$inviteToken');
      expect(find.byKey(const Key('join-open')), findsOneWidget);

      await go(tester, '/g/closed-0123456789abcdef0123456789');
      expect(find.byKey(const Key('join-closed')), findsOneWidget);
      expect(find.byKey(const Key('join-group')), findsNothing);

      await go(tester, '/g/falsch-0123456789abcdef0123456789');
      expect(find.byKey(const Key('join-gone')), findsOneWidget);
    });
  });

  testWidgets('Englisch: Texte übersetzt', (tester) async {
    final groups = FakeGiftGroupRepository(groups: [giftGroup()]);
    await pumpWishlo(tester, groups: groups, locale: const Locale('en'));
    await go(tester, '/groups/g-1');
    expect(find.text('Your share'), findsOneWidget);
    expect(find.text('Pay my share'), findsOneWidget);
  });
}
