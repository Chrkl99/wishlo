import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlo/core/router/app_routes.dart';
import 'package:wishlo/features/wishlist/domain/wish.dart';

import '../../support/fakes.dart';
import '../../support/wishlist_fakes.dart';

const mamaOverview = ProfileOverview(
  id: 'p-mama',
  name: 'Mama',
  isChild: false,
  isManager: true,
  isContact: true,
);
const mamaList = Wishlist(id: 'l-mama', kind: WishlistKind.standard);

Future<void> openMama(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('nav-profile')));
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byKey(const Key('profile-section'))))
      .push(AppRoutes.person('p-mama'));
  await tester.pumpAndSettle();
}

Future<void> tapVisible(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Profil ohne App: Wunsch zeigt, woher er kommt', (tester) async {
    final wishes = FakeWishlistRepository(
      overviews: {'p-mama': mamaOverview},
      lists: {
        'p-mama': [mamaList],
      },
      items: {
        'l-mama': [
          Wish(
            itemId: 'i-m1',
            productId: 'prod-m1',
            title: 'Kräutergarten',
            createdAt: DateTime(2026, 12, 1),
            source: WishSource.said,
            addedByMe: true,
          ),
          Wish(
            itemId: 'i-m2',
            productId: 'prod-m2',
            title: 'Kochbuch',
            createdAt: DateTime(2026, 12, 1),
            source: WishSource.other,
            sourceName: 'Sybille',
            addedByName: 'David',
          ),
          Wish(
            itemId: 'i-m3',
            productId: 'prod-m3',
            title: 'Schal',
            createdAt: DateTime(2026, 12, 1),
            addedByMe: true,
          ),
        ],
      },
    );
    await pumpWishlo(tester, wishes: wishes);
    await openMama(tester);

    expect(find.text('Mama hat es dir gesagt'), findsOneWidget);
    expect(find.text('Sybille hat es David gesagt'), findsOneWidget);
    await tester.drag(find.byType(NestedScrollView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('Woher? Antippen'), findsOneWidget);

    // fehlende Herkunft direkt auf der Karte nachtragen
    await tapVisible(tester, find.byKey(const Key('wish-source-line-i-m3')));
    expect(find.text('Woher weißt du das?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('wish-source-other')));
    await tester.pumpAndSettle();
    final save = tester.widget<FilledButton>(
      find.byKey(const Key('wish-source-save')),
    );
    expect(save.onPressed, isNull, reason: 'Name fehlt noch');
    await tester.enterText(find.byKey(const Key('wish-source-name')), ' Ute ');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wish-source-save')));
    await tester.pumpAndSettle();

    expect(wishes.sourceCalls.last, ('i-m3', WishSource.other, 'Ute'));
    expect(find.text('Ute hat es dir gesagt'), findsOneWidget);

    // im Bearbeiten-Sheet ändern
    await tapVisible(tester, find.byKey(const Key('wish-i-m1')));
    expect(find.byKey(const Key('wish-edit-source')), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('wish-edit-source')));
    await tester.tap(find.byKey(const Key('wish-source-noticed')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wish-source-save')));
    await tester.pumpAndSettle();
    expect(wishes.sourceCalls.last, ('i-m1', WishSource.noticed, null));
    expect(find.text('Du hast es mitbekommen'), findsWidgets);
  });

  testWidgets('Freier Wunsch für Profil ohne App fragt nach der Herkunft', (
    tester,
  ) async {
    final wishes = FakeWishlistRepository(
      overviews: {'p-mama': mamaOverview},
      lists: {
        'p-mama': [mamaList],
      },
      items: {'l-mama': []},
    );
    await pumpWishlo(tester, wishes: wishes);
    await openMama(tester);

    await tapVisible(tester, find.byKey(const Key('wish-add-custom')));
    expect(find.text('Wunsch für Mama eintragen'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('custom-wish-title')),
      'Seidenschal',
    );
    await tapVisible(tester, find.byKey(const Key('custom-wish-save')));
    expect(find.text('Mama hat es mir gesagt'), findsOneWidget);
    await tester.tap(find.byKey(const Key('wish-source-said')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wish-source-save')));
    await tester.pumpAndSettle();

    final item = wishes.itemsByList['l-mama']!.single;
    expect(item.title, 'Seidenschal');
    expect(item.source, WishSource.said);
    expect(find.text('Mama hat es dir gesagt'), findsOneWidget);
  });
}
