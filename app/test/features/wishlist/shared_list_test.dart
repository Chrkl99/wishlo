import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlo/core/errors/app_failure.dart';
import 'package:wishlo/features/wishlist/domain/wish.dart';

import '../../support/fakes.dart';
import '../../support/wishlist_fakes.dart';

const token = 'token-carla-0123456789abcdef0123456789';
const link = '/l/$token';

FakeWishlistRepository carlaRepo({bool canReserve = true, bool child = false}) {
  final repo = FakeWishlistRepository(
    items: {
      'l-carla': [
        wish('c1', title: 'Fahrrad', price: 39900, status: WishStatus.free),
        wish(
          'c2',
          title: 'Lampe',
          status: WishStatus.reserved,
          reservedBy: 'David',
        ),
      ],
    },
  );
  repo.sharedLists[token] = SharedWishlist(
    listId: 'l-carla',
    ownerName: child ? 'Ben' : 'Carla',
    isChild: child,
    canReserve: canReserve,
    budgetCents: 5000,
    items: const [],
  );
  return repo;
}

/// Wie ein geöffneter Link (Deep Link landet im Router).
Future<void> openLink(WidgetTester tester, String location) async {
  GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
  await tester.pumpAndSettle();
}

/// Mitschnitt des System-Teilen-Menüs.
List<Object?> mockShareSheet(WidgetTester tester) {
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
  return sent;
}

void main() {
  testWidgets('Link ohne Konto: anmelden, danach direkt in der Liste', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    await pumpWishlo(tester, auth: auth, wishes: carlaRepo());
    await openLink(tester, link);

    expect(find.byKey(const Key('login-shared-list')), findsOneWidget);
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

    expect(find.text('Wünsche von Carla'), findsOneWidget);
    expect(find.text('Fahrrad'), findsOneWidget);
    expect(find.text('Reserviert von David'), findsOneWidget);
    expect(find.byKey(const Key('shared-budget')), findsOneWidget);
  });

  testWidgets('Angemeldet: per Link reservieren und zurücknehmen', (
    tester,
  ) async {
    final wishes = carlaRepo();
    await pumpWishlo(tester, wishes: wishes);
    await openLink(tester, link);

    await tester.tap(find.byKey(const Key('wish-i-c1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wish-give')));
    await tester.pumpAndSettle();
    expect(wishes.sharedReserved, [(token, 'i-c1')]);
    expect(find.text('Von dir reserviert'), findsWidgets);

    await tester.tap(find.byKey(const Key('wish-cancel')));
    await tester.pumpAndSettle();
    expect(wishes.cancelled, ['i-c1']);

    // Schließen führt in den Feed (Link wurde direkt geöffnet)
    await tester.tapAt(const Offset(20, 20)); // Sheet schließen
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('shared-list-close')));
    await tester.pumpAndSettle();
    expect(find.text('Wünsche von Carla'), findsNothing);
  });

  testWidgets('Jemand war schneller: Hinweis und neu geladen', (tester) async {
    final wishes = carlaRepo()..failReserve = const AppFailure.conflict();
    await pumpWishlo(tester, wishes: wishes);
    await openLink(tester, link);
    await tester.tap(find.byKey(const Key('wish-i-c1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wish-give')));
    await tester.pumpAndSettle();
    expect(
      find.text('Das hat gerade jemand anderes reserviert.'),
      findsOneWidget,
    );
  });

  testWidgets('Eltern öffnen den Link ihres Kindes: sehen, reservieren nicht', (
    tester,
  ) async {
    await pumpWishlo(tester, wishes: carlaRepo(canReserve: false, child: true));
    await openLink(tester, link);
    expect(find.byKey(const Key('shared-list-own')), findsOneWidget);
    await tester.tap(find.byKey(const Key('wish-i-c1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('wish-give')), findsNothing);
  });

  testWidgets('Abgelaufener Link', (tester) async {
    await pumpWishlo(tester, wishes: FakeWishlistRepository());
    await openLink(tester, '/l/abgelaufen-0123456789abcdef0123456789');
    expect(find.byKey(const Key('shared-list-gone')), findsOneWidget);
  });

  testWidgets('Eigene Wunschliste mit einem Klick teilen', (tester) async {
    final sent = mockShareSheet(tester);
    final wishes = FakeWishlistRepository(
      overviews: {
        'p-anna': const ProfileOverview(
          id: 'p-anna',
          name: 'Anna',
          isChild: false,
          isManager: true,
          isMe: true,
        ),
      },
      lists: {
        'p-anna': [const Wishlist(id: 'l-anna', kind: WishlistKind.standard)],
      },
      items: {'l-anna': []},
    );
    await pumpWishlo(tester, wishes: wishes);
    await tester.tap(find.byIcon(Icons.card_giftcard_outlined));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('share-my-list')));
    await tester.tap(find.byKey(const Key('share-my-list')));
    await tester.pumpAndSettle();
    expect(wishes.shares.single.$1, 'l-anna');
    expect(wishes.shares.single.$2, isNull, reason: 'ohne Ablauf');
    expect(
      (sent.single! as Map)['text'],
      contains('/l/token-0123456789abcdef0123456789abcdef'),
    );

    // Zweites Mal: derselbe Link, kein neuer
    await tester.tap(find.byKey(const Key('share-my-list')));
    await tester.pumpAndSettle();
    expect(wishes.shares, hasLength(1));
    expect(sent, hasLength(2));
  });
}
