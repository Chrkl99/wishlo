import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:wishlo/core/router/app_routes.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlo/features/profile/domain/friend.dart';
import 'package:wishlo/features/profile/domain/profile.dart';

import '../../support/fakes.dart';

const carla = FriendSummary(
  profileId: 'p-carla',
  name: 'Carla',
  handle: 'carla',
  relation: FriendRelation.incoming,
);
const david = FriendSummary(
  profileId: 'p-david',
  name: 'David',
  handle: 'david',
  relation: FriendRelation.none,
);

Future<void> openFriends(WidgetTester tester) async {
  await tester.tap(find.text('Profil'));
  await tester.pumpAndSettle();
  // Freundesliste hinter dem Zähler "Freunde"; ohne Zähler direkt öffnen
  GoRouter.of(tester.element(find.byKey(const Key('profile-section'))))
      .push(AppRoutes.friends);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Eingehende Anfrage annehmen macht Carla zur Freundin', (
    tester,
  ) async {
    final friends = FakeFriendsRepository(people: [carla, david]);
    await pumpWishlo(tester, friends: friends);
    await openFriends(tester);

    expect(
      find.text('Noch keine Freunde. Such nach Name oder @Benutzername.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Anfragen'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('accept-p-carla')));
    await tester.pumpAndSettle();
    expect(find.text('Keine offenen Anfragen.'), findsOneWidget);

    await tester.tap(find.text('Freunde').last);
    await tester.pumpAndSettle();
    expect(find.text('Carla'), findsOneWidget);
  });

  testWidgets('Suche findet David und schickt eine Anfrage', (tester) async {
    final friends = FakeFriendsRepository(people: [carla, david]);
    await pumpWishlo(tester, friends: friends);
    await openFriends(tester);

    await tester.tap(find.text('Suchen'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('friend-search')), '@dav');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('add-p-david')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Angefragt'), findsOneWidget);
    expect(friends.people.last.relation, FriendRelation.outgoing);
  });

  testWidgets('Kind anlegen wechselt direkt ins Kinderprofil', (tester) async {
    final profiles = FakeProfileRepository(MyProfiles(main: mainProfile()));
    await pumpWishlo(tester, profiles: profiles);
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    // Kinderprofile über den kleinen Knopf oben rechts
    await tester.tap(find.byKey(const Key('open-children')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-child')));
    await tester.pumpAndSettle();

    final create = find.byKey(const Key('child-create'));
    expect(tester.widget<FilledButton>(create).onPressed, isNull);

    await tester.enterText(find.byKey(const Key('child-name')), 'Mia');
    final year = (DateTime.now().year - 4).toString();
    await pickDropdown(tester, const Key('birthday-day'), '1');
    await pickDropdown(tester, const Key('birthday-month'), 'Januar');
    await pickDropdown(tester, const Key('birthday-year'), year);
    expect(find.text('Der Feed zeigt Ideen für 3–5 Jahre.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('avatar-bunny')));
    await tester.tap(create);
    await tester.pumpAndSettle();

    expect(profiles.profiles.children.single.name, 'Mia');
    expect(find.text('Du likst gerade für Mia'), findsOneWidget);
  });
}
