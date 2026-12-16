import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:wishlo/core/router/app_routes.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlo/core/errors/app_failure.dart';
import 'package:wishlo/features/profile/domain/friend.dart';
import 'package:wishlo/features/profile/domain/profile.dart';
import 'package:wishlo/features/wishlist/domain/wish.dart';

import '../../support/fakes.dart';
import '../../support/wishlist_fakes.dart';

const annaOverview = ProfileOverview(
  id: 'p-anna',
  name: 'Anna',
  isChild: false,
  handle: 'anna',
  isManager: true,
  isMe: true,
  wishCount: 2,
  views30d: 7,
);
const carlaOverview = ProfileOverview(
  id: 'p-carla',
  name: 'Carla',
  isChild: false,
  handle: 'carla',
  isFriend: true,
  wishCount: 3,
);
const benOverview = ProfileOverview(
  id: 'p-ben',
  name: 'Ben',
  isChild: true,
  isManager: true,
);

const annaList = Wishlist(id: 'l-anna', kind: WishlistKind.standard);
const carlaList = Wishlist(id: 'l-carla', kind: WishlistKind.standard);
const benList = Wishlist(id: 'l-ben', kind: WishlistKind.standard);

FakeWishlistRepository repo() => FakeWishlistRepository(
  overviews: {
    'p-anna': annaOverview,
    'p-carla': carlaOverview,
    'p-ben': benOverview,
  },
  lists: {
    'p-anna': [annaList],
    'p-carla': [carlaList],
    'p-ben': [benList],
  },
  items: {
    // Inhaberin sieht keinen Status
    'l-anna': [
      wish('a1', title: 'Espressomaschine'),
      wish('a2', title: 'Buch'),
    ],
    'l-carla': [
      wish('c1', title: 'Fahrrad', price: 39900, status: WishStatus.free),
      wish(
        'c2',
        title: 'Kochbuch',
        price: 2499,
        category: 'books',
        status: WishStatus.free,
      ),
      wish(
        'c3',
        title: 'Lampe',
        price: 4999,
        status: WishStatus.reserved,
        reservedBy: 'David',
      ),
    ],
    'l-ben': [
      wish(
        'b1',
        title: 'Lego',
        price: 5999,
        status: WishStatus.reserved,
        reservedBy: 'Oma Gerda',
      ),
      wish('b2', title: 'Ball', price: 1999, status: WishStatus.free),
      wish('b3', title: 'Puzzle', price: 1499, status: WishStatus.free),
    ],
  },
  owned: {
    'p-anna': [const OwnedProduct(productId: 'o1', title: 'Kopfhörer')],
  },
);

Future<void> openProfile(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.card_giftcard_outlined));
  await tester.pumpAndSettle();
}

/// Kopf etwas hochschieben, damit die erste Reihe Wünsche sichtbar ist.
Future<void> scrollToWishes(WidgetTester tester) async {
  await tester.drag(find.byType(NestedScrollView), const Offset(0, -200));
  await tester.pumpAndSettle();
}

Future<void> openCarla(WidgetTester tester) async {
  await openProfile(tester);
  // Freundesliste hinter dem Zähler "Freunde"; ohne Zähler direkt öffnen
  GoRouter.of(tester.element(find.byKey(const Key('profile-section'))))
      .push(AppRoutes.friends);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Carla'));
  await tester.pumpAndSettle();
}

Future<void> openBen(WidgetTester tester) async {
  await openProfile(tester);
  // Kinderprofile über den kleinen Knopf oben rechts
  await tester.tap(find.byKey(const Key('open-children')));
  await tester.pumpAndSettle();
  final ben = find.text('Ben');
  await tester.ensureVisible(ben);
  await tester.pumpAndSettle();
  await tester.tap(ben);
  await tester.pumpAndSettle();
}

Future<void> tapVisible(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

const carlaFriend = FriendSummary(
  profileId: 'p-carla',
  name: 'Carla',
  handle: 'carla',
  relation: FriendRelation.friend,
);

void main() {
  testWidgets('Eigenes Profil: Wünsche ohne Status, ohne Aufrufe, Tabs', (
    tester,
  ) async {
    await pumpWishlo(tester, wishes: repo());
    await openProfile(tester);
    await scrollToWishes(tester);

    expect(find.text('Espressomaschine'), findsOneWidget);
    expect(find.byKey(const Key('wish-status-i-a1')), findsNothing);
    // Aufrufe stehen nicht mehr im eigenen Profil
    expect(find.byKey(const Key('profile-views')), findsNothing);

    await tapVisible(tester, find.text('Hab ich schon'));
    expect(find.text('Kopfhörer'), findsOneWidget);

    await tapVisible(tester, find.byKey(const Key('tab-saved')));
    expect(
      find.text(
        'Gespeicherte Videos siehst nur du. Tipp im Feed auf „Merken“.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Wunsch bearbeiten: Priorität, Notiz, ausblenden', (
    tester,
  ) async {
    final wishes = repo();
    await pumpWishlo(tester, wishes: wishes);
    await openProfile(tester);
    await scrollToWishes(tester);

    await tapVisible(tester, find.byKey(const Key('wish-i-a1')));
    expect(find.byKey(const Key('wish-edit-status')), findsNothing);
    await tester.tap(find.byKey(const Key('wish-priority')));
    await tester.enterText(find.byKey(const Key('wish-note')), '  in Schwarz ');
    await tapVisible(tester, find.byKey(const Key('wish-hidden')));
    await tapVisible(tester, find.byKey(const Key('wish-save')));

    final saved = wishes.itemsByList['l-anna']!.first;
    expect(saved.priority, 2);
    expect(saved.note, 'in Schwarz');
    expect(saved.hidden, isTrue);
    expect(find.text('Wünsche ich mir sehr'), findsWidgets);
  });

  testWidgets('Wunsch löschen fragt nach und entfernt ihn', (tester) async {
    final wishes = repo();
    await pumpWishlo(tester, wishes: wishes);
    await openProfile(tester);
    await scrollToWishes(tester);

    await tapVisible(tester, find.byKey(const Key('wish-i-a2')));
    await tapVisible(tester, find.byKey(const Key('wish-remove')));
    await tester.tap(find.byKey(const Key('confirm-remove-wish')));
    await tester.pumpAndSettle();

    expect(wishes.removed, ['i-a2']);
    expect(find.text('Buch'), findsNothing);
    expect(find.text('Wunsch gelöscht'), findsOneWidget);
  });

  testWidgets('Besucher: von Freundesliste zu Carla, schenken, zurücknehmen', (
    tester,
  ) async {
    final wishes = repo();
    await pumpWishlo(
      tester,
      wishes: wishes,
      friends: FakeFriendsRepository(people: [carlaFriend]),
    );
    await openCarla(tester);

    expect(find.text('@carla'), findsOneWidget);
    expect(find.text('Reserviert von David'), findsOneWidget);

    await tapVisible(tester, find.byKey(const Key('wish-i-c1')));
    expect(find.byKey(const Key('wish-start-group')), findsOneWidget);
    await tester.tap(find.byKey(const Key('wish-give')));
    await tester.pumpAndSettle();
    expect(wishes.reserved, ['i-c1']);
    expect(find.text('Von dir reserviert'), findsWidgets);

    await tester.tap(find.byKey(const Key('wish-cancel')));
    await tester.pumpAndSettle();
    expect(wishes.cancelled, ['i-c1']);
  });

  testWidgets('Besucher: Konflikt beim Reservieren wird erklärt', (
    tester,
  ) async {
    final wishes = repo()..failReserve = const AppFailure.conflict();
    await pumpWishlo(
      tester,
      wishes: wishes,
      friends: FakeFriendsRepository(people: [carlaFriend]),
    );
    await openCarla(tester);

    await tapVisible(tester, find.byKey(const Key('wish-i-c2')));
    await tester.tap(find.byKey(const Key('wish-give')));
    await tester.pumpAndSettle();
    expect(
      find.text('Das hat gerade jemand anderes reserviert.'),
      findsOneWidget,
    );
  });

  testWidgets('Besucher: reservierte Wünsche zeigen kein Schenken', (
    tester,
  ) async {
    await pumpWishlo(
      tester,
      wishes: repo(),
      friends: FakeFriendsRepository(people: [carlaFriend]),
    );
    await openCarla(tester);
    await tapVisible(tester, find.byKey(const Key('wish-i-c3')));
    expect(find.byKey(const Key('wish-give')), findsNothing);
    expect(find.byKey(const Key('wish-reserved-info')), findsOneWidget);
  });

  testWidgets('Besucher: Preisfilter', (tester) async {
    await pumpWishlo(
      tester,
      wishes: repo(),
      friends: FakeFriendsRepository(people: [carlaFriend]),
    );
    await openCarla(tester);

    await tester.tap(find.byKey(const Key('wish-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter-price-lt_25')));
    await tapVisible(tester, find.byKey(const Key('filter-apply')));

    expect(find.text('Kochbuch'), findsOneWidget);
    expect(find.text('Fahrrad'), findsNothing);

    await tester.tap(find.byKey(const Key('wish-filter')));
    await tester.pumpAndSettle();
    // Nur ein Preisbereich gleichzeitig
    await tester.tap(find.byKey(const Key('filter-price-gte_250')));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(const Key('filter-apply')));
    expect(find.text('Fahrrad'), findsOneWidget);
    expect(find.text('Kochbuch'), findsNothing);
  });

  group('Kinderliste', () {
    Future<FakeWishlistRepository> pumpBen(WidgetTester tester) async {
      final wishes = repo();
      await pumpWishlo(
        tester,
        wishes: wishes,
        profiles: FakeProfileRepository(
          MyProfiles(main: mainProfile(), children: [childProfile()]),
        ),
      );
      await openBen(tester);
      return wishes;
    }

    testWidgets('Eltern sehen, wer reserviert hat', (tester) async {
      await pumpBen(tester);
      expect(find.text('Reserviert von Oma Gerda'), findsOneWidget);
      await tester.tap(find.byKey(const Key('wish-i-b1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('wish-edit-status')), findsOneWidget);
    });

    testWidgets('Neue Liste mit Budget anlegen und Wünsche übernehmen', (
      tester,
    ) async {
      final wishes = await pumpBen(tester);

      await tester.tap(find.byKey(const Key('list-new')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('list-title')),
        'Weihnachten',
      );
      await tester.enterText(find.byKey(const Key('list-budget')), '80');
      await tapVisible(tester, find.byKey(const Key('list-save')));

      final created = wishes.listsByProfile['p-ben']!.last;
      expect(created.title, 'Weihnachten');
      expect(created.budgetCents, 8000);
      expect(find.byKey(const Key('list-budget-info')), findsOneWidget);
      expect(find.textContaining('80,00'), findsOneWidget);

      await tester.tap(find.byKey(const Key('list-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Wünsche hinzufügen'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('add-wish-prod-b2')));
      await tester.tap(find.byKey(const Key('add-wish-prod-b3')));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const Key('add-wishes-confirm')));

      expect(wishes.itemsByList[created.id], hasLength(2));
      expect(find.text('2 Wünsche hinzugefügt'), findsOneWidget);
      expect(find.text('Ball'), findsOneWidget);
    });

    testWidgets('Liste löschen', (tester) async {
      final wishes = await pumpBen(tester);
      await tester.tap(find.byKey(const Key('list-new')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('list-title')), 'Ostern');
      await tapVisible(tester, find.byKey(const Key('list-save')));

      await tester.tap(find.byKey(const Key('list-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('list-menu-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-delete-list')));
      await tester.pumpAndSettle();

      expect(wishes.listsByProfile['p-ben'], hasLength(1));
      expect(find.text('Liste gelöscht'), findsOneWidget);
      expect(find.text('Lego'), findsOneWidget);
    });

    testWidgets('Sortieren speichert die neue Reihenfolge', (tester) async {
      final wishes = await pumpBen(tester);
      await tester.tap(find.byKey(const Key('wish-sort')));
      await tester.pumpAndSettle();

      final handle = find.descendant(
        of: find.byKey(const Key('sort-i-b1')),
        matching: find.byIcon(Icons.drag_handle),
      );
      final gesture = await tester.startGesture(tester.getCenter(handle));
      await tester.pump(const Duration(milliseconds: 600));
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(const Offset(0, 20));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      await tester.pumpAndSettle();

      expect(wishes.reorders, isNotEmpty);
      expect(wishes.reorders.last.first, isNot('i-b1'));
    });

    testWidgets('Teilen-Link erstellen und widerrufen', (tester) async {
      final sent = <Object?>[];
      const channel = MethodChannel('dev.fluttercommunity.plus/share');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        sent.add(call.arguments);
        return 'dev.fluttercommunity.plus/share/success';
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      final wishes = await pumpBen(tester);
      await tester.tap(find.byKey(const Key('list-share')));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const Key('share-create')));

      expect(wishes.shares.single.$1, 'l-ben');
      expect(
        (sent.single! as Map)['text'],
        contains('/l/token-0123456789abcdef0123456789abcdef'),
      );
      expect(find.byKey(const Key('share-active')), findsOneWidget);
      expect(find.byKey(const Key('share-send')), findsOneWidget);

      await tapVisible(tester, find.byKey(const Key('share-revoke')));
      expect(wishes.revoked, ['l-ben']);
    });
  });
}
