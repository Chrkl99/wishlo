import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlo/core/router/app_routes.dart';
import 'package:wishlo/features/feed/domain/feed_item.dart';
import 'package:wishlo/features/profile/domain/friend.dart';
import 'package:wishlo/features/profile/domain/profile.dart';
import 'package:wishlo/features/search/domain/search_models.dart';

import '../../support/fakes.dart';
import '../../support/feed_fakes.dart';
import '../../support/search_fakes.dart';

const _carla = FriendSummary(
  profileId: 'p-carla',
  name: 'Carla',
  handle: 'carla',
  relation: FriendRelation.friend,
);
const _david = FriendSummary(
  profileId: 'p-david',
  name: 'David',
  relation: FriendRelation.friend,
);

const _espresso = ProductPage(
  id: 'prod-1',
  title: 'Siebträger-Espressomaschine',
  brand: 'Barista Co.',
  categorySlug: 'kitchen',
  priceFromCents: 12994,
  satisfaction: SatisfactionSummary([0, 0, 1, 0, 3]),
  videos: [
    VideoHit(
      videoId: 'v1',
      playbackId: 'mock-v1',
      caption: 'Perfekter Espresso',
    ),
  ],
);

/// Nach Eingabe kurz warten (Suche wartet 300 ms auf weitere Tasten).
Future<void> settleSearch(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Suche: Personen, Geschenke, Produktseite mit Bewertung, Verlauf',
    (tester) async {
      final search = FakeSearchRepository(
        peopleHits: const [
          PersonHit(
            profileId: 'p-carla',
            name: 'Carla',
            handle: 'carla',
            relation: PersonRelation.friend,
          ),
        ],
        giftHits: const [
          GiftHit(
            productId: 'prod-1',
            title: 'Siebträger-Espressomaschine',
            brand: 'Barista Co.',
            priceFromCents: 12994,
            videoCount: 1,
          ),
        ],
        pages: {'prod-1': _espresso},
      );
      await pumpWishlo(
        tester,
        search: search,
        feed: FakeFeedRepository(forYou: [feedItem('v1')]),
        friends: FakeFriendsRepository(people: const [_carla]),
      );

      await tester.tap(find.byKey(const Key('feed-search')));
      await tester.pumpAndSettle();
      // Ohne Eingabe: Freunde zum schnellen Öffnen
      expect(find.text('Deine Freunde'), findsOneWidget);
      expect(find.byKey(const Key('search-friend-p-carla')), findsOneWidget);

      await tester.enterText(find.byKey(const Key('search-field')), 'c');
      await tester.pump();
      expect(find.text('Bitte mindestens 2 Zeichen eingeben.'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('search-field')), 'car');
      await settleSearch(tester);
      expect(find.byKey(const Key('person-p-carla')), findsOneWidget);
      expect(find.text('@carla · Befreundet'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('search-field')), 'espresso');
      await tester.tap(find.byKey(const Key('search-tab-gifts')));
      await settleSearch(tester);
      expect(find.text('Barista Co. · ab 129,94 € · 1 Video'), findsOneWidget);

      await tester.tap(find.byKey(const Key('gift-prod-1')));
      await tester.pumpAndSettle();
      expect(find.text('Siebträger-Espressomaschine'), findsOneWidget);
      expect(find.text('ab 129,94 €'), findsOneWidget);
      expect(find.text('4,5 von 5 · 4 Bewertungen'), findsOneWidget);
      // Videos zum Produkt stehen unten auf der Seite
      await tester.scrollUntilVisible(
        find.byKey(const Key('product-video-v1')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.byKey(const Key('product-video-v1')), findsOneWidget);

      await tester.tap(find.byKey(const Key('product-wish')));
      await tester.pumpAndSettle();
      expect(find.text('Auf meiner Wunschliste'), findsOneWidget);
      expect(search.reactions.single, ('prod-1', Reaction.wish, true));

      // "Hab ich" fragt kurz nach der Zufriedenheit
      await tester.tap(find.byKey(const Key('product-owned')));
      await tester.pumpAndSettle();
      expect(find.text('Wie viele Sterne gibst du?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('star-5')));
      await tester.pump();
      expect(find.text('Begeistert'), findsOneWidget);
      await tester.tap(find.byKey(const Key('satisfaction-save')));
      await tester.pumpAndSettle();
      expect(search.ratings.single, ('p-anna', 'prod-1', Satisfaction.five));
      expect(find.text('Danke für deine Bewertung!'), findsOneWidget);
      expect(find.byKey(const Key('product-my-rating')), findsOneWidget);

      // Zurück: der Begriff steht im Verlauf
      GoRouter.of(tester.element(find.byKey(const Key('product-wish')))).pop();
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('search-field')), '');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('recent-espresso')), findsOneWidget);
      await tester.tap(find.byKey(const Key('search-clear-recent')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('recent-espresso')), findsNothing);
    },
  );

  testWidgets('Kindermodus: Suche ohne Personen', (tester) async {
    await pumpWishlo(
      tester,
      feed: FakeFeedRepository(forYou: [feedItem('v1')]),
      profiles: FakeProfileRepository(
        MyProfiles(main: mainProfile(), children: [childProfile()]),
      ),
      prefs: {'active_profile_id': 'p-ben'},
    );
    await tester.tap(find.byKey(const Key('feed-search')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('search-field')), 'lego');
    await settleSearch(tester);
    expect(find.byKey(const Key('search-tab-people')), findsNothing);
    expect(find.byKey(const Key('search-tab-gifts')), findsOneWidget);
  });

  testWidgets('Tab Freunde: einen Freund wählen, nur seine Likes sehen', (
    tester,
  ) async {
    final repo = FakeFeedRepository(
      friends: [
        feedItem(
          'f1',
          title: 'Waffeleisen',
          friendName: 'Carla',
          friendProfileId: 'p-carla',
          friendActivity: FriendActivity.liked,
        ),
        feedItem(
          'f2',
          title: 'Kartenspiel',
          friendName: 'David',
          friendProfileId: 'p-david',
          friendActivity: FriendActivity.created,
        ),
      ],
    );
    await pumpWishlo(
      tester,
      feed: repo,
      friends: FakeFriendsRepository(people: const [_carla, _david]),
    );

    expect(find.byKey(const Key('friend-strip')), findsNothing);
    await tester.tap(find.byKey(const Key('tab-friends')));
    await tester.pumpAndSettle();
    expect(find.text('Waffeleisen'), findsOneWidget);

    // Knopf „Alle“ öffnet die Auswahl mit Suche
    await tester.tap(find.byKey(const Key('friend-pick')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('friend-all')), findsOneWidget);
    await tester.tap(find.byKey(const Key('friend-p-david')));
    await tester.pumpAndSettle();
    expect(repo.fetchCalls.last.friendId, 'p-david');
    expect(find.text('Kartenspiel'), findsOneWidget);
    expect(find.text('Waffeleisen'), findsNothing);

    await tester.tap(find.byKey(const Key('friend-pick')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('friend-all')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('friend-open-profile')), findsNothing);
    expect(find.text('Waffeleisen'), findsOneWidget);
  });

  testWidgets('Hab ich im Feed: wie zufrieden plus ein Satz', (tester) async {
    final search = FakeSearchRepository();
    final repo = FakeFeedRepository(
      forYou: [feedItem('v1', title: 'Rucksack')],
    );
    await pumpWishlo(tester, feed: repo, search: search);

    await tester.tap(find.byKey(const Key('action-gift')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('action-owned')));
    await tester.pumpAndSettle();
    expect(repo.reactions.single, ('prod-v1', Reaction.owned, true));
    expect(find.byKey(const Key('satisfaction-sheet')), findsOneWidget);
    await tester.tap(find.byKey(const Key('star-3')));
    await tester.enterText(
      find.byKey(const Key('owned-comment')),
      'Bequem, aber etwas schwer',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('satisfaction-save')));
    await tester.pumpAndSettle();
    expect(search.ratings.single, ('p-anna', 'prod-v1', Satisfaction.three));
    expect(search.comments.single, 'Bequem, aber etwas schwer');
  });

  test('Sterne: alte Werte lesbar, Durchschnitt stimmt', () {
    expect(Satisfaction.fromDb('happy'), Satisfaction.five);
    expect(Satisfaction.fromDb('4'), Satisfaction.four);
    expect(Satisfaction.fromDb('9'), isNull);
    expect(const SatisfactionSummary([0, 0, 1, 0, 3]).average, 4.5);
    expect(const OwnedFeedback(rating: Satisfaction.two).isNegative, isTrue);
    expect(const OwnedFeedback(rating: Satisfaction.three).isNegative, isFalse);
  });

  test('Negative "Hab ich schon"-Rückmeldung wird erkannt', () {
    expect(
      const OwnedFeedback(rating: Satisfaction.unhappy).isNegative,
      isTrue,
    );
    expect(
      const OwnedFeedback(comment: 'Leider nach einer Woche kaputt').isNegative,
      isTrue,
    );
    expect(
      const OwnedFeedback(
        rating: Satisfaction.happy,
        comment: 'Nicht zu laut, super',
      ).isNegative,
      isFalse,
    );
    expect(
      const OwnedFeedback(comment: 'Nutze ich jeden Tag').isNegative,
      isFalse,
    );
  });

  testWidgets('Hab ich im Feed: Bewertung überspringen', (tester) async {
    final search = FakeSearchRepository();
    await pumpWishlo(
      tester,
      feed: FakeFeedRepository(forYou: [feedItem('v1')]),
      search: search,
    );
    await tester.tap(find.byKey(const Key('action-gift')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('action-owned')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('satisfaction-skip')));
    await tester.pumpAndSettle();
    expect(search.ratings, isEmpty);
    expect(
      find.text('Als „Hab ich schon“ markiert – niemand schenkt es doppelt.'),
      findsOneWidget,
    );
  });

  testWidgets('Vormerken: Person suchen, Einschätzung „hat sie schon“', (
    tester,
  ) async {
    final repo = FakeFeedRepository(forYou: [feedItem('v1')]);
    final search = FakeSearchRepository(
      peopleHits: const [
        PersonHit(
          profileId: 'p-eva',
          name: 'Eva',
          handle: 'eva',
          relation: PersonRelation.none,
        ),
      ],
      fits: {'p-eva': const GiftFit(verdict: FitVerdict.owned, name: 'Eva')},
    );
    await pumpWishlo(tester, feed: repo, search: search);

    await tester.tap(find.byKey(const Key('action-gift')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('action-earmark')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('earmark-search')), 'ev');
    await settleSearch(tester);
    await tester.tap(find.byKey(const Key('person-p-eva')));
    await tester.pumpAndSettle();
    expect(find.text('Eva hat das schon.'), findsOneWidget);

    // Andere Person wählen geht zurück zur Auswahl
    await tester.tap(find.byKey(const Key('earmark-other')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('earmark-search')), findsOneWidget);
    expect(repo.earmarkList, isEmpty);
  });

  testWidgets('Meine Vormerkungen: nach Person, freien Namen verknüpfen', (
    tester,
  ) async {
    final search = FakeSearchRepository(
      earmarks: const [
        MyEarmark(
          id: 'e1',
          productId: 'prod-1',
          productTitle: 'Waffeleisen',
          forProfileId: 'p-carla',
          forName: 'Carla',
        ),
        MyEarmark(
          id: 'e2',
          productId: 'prod-2',
          productTitle: 'E-Reader',
          forName: 'Mama',
        ),
      ],
      peopleHits: const [
        PersonHit(
          profileId: 'p-carla',
          name: 'Carla',
          relation: PersonRelation.friend,
        ),
      ],
    );
    await pumpWishlo(tester, search: search);
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    // „Meine Ideen“ ist eine eigene Seite (Route), kein Knopf im Profil mehr
    unawaited(
      GoRouter.of(tester.element(find.byKey(const Key('open-settings'))))
          .push(AppRoutes.earmarks),
    );
    await tester.pumpAndSettle();

    expect(find.text('Meine Ideen'), findsOneWidget);
    expect(find.byKey(const Key('earmark-group-p-carla')), findsOneWidget);
    expect(find.byKey(const Key('earmark-item-e1')), findsOneWidget);
    expect(find.text('Mama'), findsOneWidget);

    await tester.tap(find.byKey(const Key('earmark-link-label:Mama')));
    await tester.pumpAndSettle();
    expect(find.text('„Mama“ mit einem Profil verknüpfen'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('pick-person-search')), 'car');
    await settleSearch(tester);
    await tester.tap(find.byKey(const Key('person-p-carla')));
    await tester.pumpAndSettle();
    expect(search.links.single, ('e2', 'p-carla'));
    expect(find.text('Mit Carla verknüpft'), findsOneWidget);
  });
}
