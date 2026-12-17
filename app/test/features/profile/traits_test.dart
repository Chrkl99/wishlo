import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlo/core/router/app_routes.dart';
import 'package:wishlo/features/profile/domain/friend.dart';
import 'package:wishlo/features/profile/domain/profile.dart';

import '../../support/fakes.dart';

final mama = Profile(
  id: 'c-mama',
  accountId: 'acc-anna',
  type: ProfileType.contact,
  name: 'Mama',
  visibility: ProfileVisibility.link,
);

Future<void> go(WidgetTester tester, String location) async {
  GoRouter.of(tester.element(find.byType(Scaffold).first)).push(location);
  await tester.pumpAndSettle();
}

final _form = find.descendant(
  of: find.byKey(const Key('traits-form')),
  matching: find.byType(Scrollable),
);

Future<void> tapChip(WidgetTester tester, String key) async {
  final chip = find.byKey(Key('trait-$key'));
  await tester.scrollUntilVisible(chip, 120, scrollable: _form);
  await tester.tap(chip);
  await tester.pump();
}

void main() {
  testWidgets('Steckbrief für Mama: eine Antwort je Frage, bis zu 3 Themen', (
    tester,
  ) async {
    final profiles = FakeProfileRepository(
      MyProfiles(main: mainProfile(), contacts: [mama]),
    );
    await pumpWishlo(tester, profiles: profiles);
    await go(tester, AppRoutes.traits('c-mama'));

    expect(find.text('Steckbrief von Mama'), findsOneWidget);
    expect(find.textContaining('kann nichts liken'), findsOneWidget);

    await tapChip(tester, 'age:30_49');
    await tapChip(tester, 'age:50_64'); // ersetzt 30–49
    await tapChip(tester, 'leisure:cozy');
    for (final t in ['cooking', 'garden', 'books', 'tech']) {
      await tapChip(tester, 'topic:$t'); // das vierte zählt nicht
    }
    final save = find.byKey(const Key('traits-save'));
    await tester.scrollUntilVisible(save, 120, scrollable: _form);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(profiles.traits['c-mama'], {
      'age:50_64',
      'leisure:cozy',
      'topic:cooking',
      'topic:garden',
      'topic:books',
    });
  });

  testWidgets('Entdecken: Mama auswählbar, ohne Steckbrief Hinweis darauf', (
    tester,
  ) async {
    final profiles = FakeProfileRepository(
      MyProfiles(main: mainProfile(), contacts: [mama]),
    );
    final friends = FakeFriendsRepository(
      people: [
        const FriendSummary(
          profileId: 'p-carla',
          name: 'Carla',
          relation: FriendRelation.friend,
        ),
      ],
    );
    await pumpWishlo(tester, profiles: profiles, friends: friends);
    await tester.tap(find.byKey(const Key('tab-friends')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('friend-pick')));
    await tester.pumpAndSettle();

    expect(find.text('Ohne App'), findsOneWidget);
    await tester.tap(find.byKey(const Key('friend-c-mama')));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Füll zuerst den Steckbrief für Mama aus, dann siehst du hier '
        'passende Ideen.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('feed-contact-traits')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('traits-form')), findsOneWidget);
  });
}
