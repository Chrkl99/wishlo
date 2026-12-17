import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlo/features/feed/domain/comment.dart';
import 'package:wishlo/features/feed/domain/feed_item.dart';
import 'package:wishlo/features/profile/domain/friend.dart';
import 'package:wishlo/features/profile/domain/profile.dart';
import 'package:wishlo/features/search/domain/search_models.dart';
import 'package:wishlo/features/wishlist/domain/wish.dart';

import '../../support/fakes.dart';
import '../../support/feed_fakes.dart';
import '../../support/search_fakes.dart';
import '../../support/wishlist_fakes.dart';

final items = [
  feedItem('v1', title: 'Siebträger', likes: 2, comments: 1, isAd: true),
  feedItem('v2', title: 'E-Reader', price: null),
  feedItem('v3', title: 'Rucksack'),
  feedItem('v4', title: 'Kopfhörer'),
  feedItem('v5', title: 'Kartenspiel'),
];

Finder onPage(String videoId, Finder f) =>
    find.descendant(of: find.byKey(ValueKey(videoId)), matching: f);

void main() {
  testWidgets(
    'Feed zeigt Video mit Produktkarte, lädt zwei voraus, spielt nur eins',
    (tester) async {
      final videos = FakeVideoFactory();
      await pumpWishlo(
        tester,
        feed: FakeFeedRepository(forYou: items),
        videos: videos,
      );

      expect(find.text('Siebträger'), findsOneWidget);
      expect(find.text('ab 129,94 €'), findsOneWidget);
      expect(find.byKey(const Key('ad-label')), findsOneWidget);
      // Schlanke Produktzeile, Preise erst auf der Produktseite
      expect(find.byKey(const Key('action-gift')), findsOneWidget);
      expect(find.text('Wo am günstigsten?'), findsNothing);

      expect(videos.alive, hasLength(3), reason: 'aktuelle + 2 voraus');
      expect(videos.alive.where((h) => h.playing), hasLength(1));
      expect(videos.created.first.playing, isTrue);
    },
  );

  testWidgets('Wischen: nächstes Video spielt, Verweildauer wird gemeldet', (
    tester,
  ) async {
    final videos = FakeVideoFactory();
    final repo = FakeFeedRepository(forYou: items);
    await pumpWishlo(tester, feed: repo, videos: videos);

    await tester.pump(const Duration(seconds: 2));
    await tester.fling(
      find.byKey(const ValueKey('v1')),
      const Offset(0, -600),
      2000,
    );
    await tester.pumpAndSettle();

    expect(find.text('E-Reader'), findsOneWidget);
    final playing = videos.alive.where((h) => h.playing).toList();
    expect(playing, hasLength(1));
    expect(playing.single.url.toString(), isNot(contains('v1')));
    expect(videos.alive, hasLength(4), reason: 'vorige + aktuelle + 2 voraus');
    expect(repo.views.map((v) => v.$1), ['v1']);
  });

  testWidgets('Tipp auf den Ersteller öffnet sein Wunschprofil', (
    tester,
  ) async {
    final wishes = FakeWishlistRepository(
      overviews: {
        'p-Eva': const ProfileOverview(
          id: 'p-Eva',
          name: 'Eva',
          isChild: false,
          handle: 'eva',
        ),
      },
      lists: {
        'p-Eva': [const Wishlist(id: 'l-eva', kind: WishlistKind.standard)],
      },
      items: {
        'l-eva': [wish('e1', title: 'Hängematte', status: WishStatus.free)],
      },
    );
    await pumpWishlo(
      tester,
      feed: FakeFeedRepository(forYou: items),
      wishes: wishes,
    );
    await tester.tap(find.byKey(const Key('creator-v1')));
    await tester.pumpAndSettle();
    expect(find.text('@eva'), findsOneWidget);
    expect(find.text('Hängematte'), findsOneWidget);
  });

  testWidgets('Gefällt mir per Herz und per Doppeltipp', (tester) async {
    final repo = FakeFeedRepository(forYou: items);
    await pumpWishlo(tester, feed: repo);

    await tester.tap(onPage('v1', find.byKey(const Key('action-like'))));
    await tester.pumpAndSettle();
    // Herz heißt nur "Gefällt mir" – kein Wunsch, keine Wunschliste
    expect(find.text('Auf deiner Wunschliste'), findsNothing);
    expect(onPage('v1', find.text('3')), findsOneWidget);
    expect(repo.reactions.single, ('prod-v1', Reaction.like, true));
    // Beim ersten Like einmal erklären, wofür das Herz zählt
    expect(
      find.text(
        'Gefällt dir – dein Feed lernt daraus. Auf deine Wunschliste kommt '
        'es nur mit „Wünsch ich mir“.',
      ),
      findsOneWidget,
    );

    // Doppeltipp auf ein schon geliktes Video nimmt nichts zurück
    await tester.tap(find.byKey(const Key('video-v1')));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byKey(const Key('video-v1')));
    await tester.pumpAndSettle();
    expect(repo.reactions, hasLength(1));
  });

  testWidgets('Menü (…): "Nicht mein Ding" nimmt das Video raus', (
    tester,
  ) async {
    final repo = FakeFeedRepository(forYou: items);
    await pumpWishlo(tester, feed: repo);

    await tester.tap(find.byKey(const Key('action-more')).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-not-interested')));
    await tester.pumpAndSettle();

    expect(find.text('Siebträger'), findsNothing);
    expect(find.text('E-Reader'), findsOneWidget);
    expect(find.text('Verstanden – du siehst weniger davon.'), findsOneWidget);
    expect(repo.reactions.single.$2, Reaction.notInterested);
  });

  testWidgets('Video melden', (tester) async {
    final repo = FakeFeedRepository(forYou: items);
    await pumpWishlo(tester, feed: repo);

    await tester.tap(find.byKey(const Key('action-more')).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-report')));
    await tester.pumpAndSettle();
    // Absenden erst nach Auswahl eines Grundes
    final submit = find.byKey(const Key('report-submit'));
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    await tester.tap(find.byKey(const Key('report-misleading')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('report-details')),
      'Preis stimmt nicht',
    );
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(repo.reports.single, (ReportTarget.video, 'v1'));
    expect(repo.reportReasons.single, (
      ReportReason.misleading,
      'Preis stimmt nicht',
    ));
    expect(find.text('Siebträger'), findsNothing);
  });

  testWidgets('Video melden: "Etwas anderes" braucht eine Beschreibung', (
    tester,
  ) async {
    final repo = FakeFeedRepository(forYou: items);
    await pumpWishlo(tester, feed: repo);

    await tester.tap(find.byKey(const Key('action-more')).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-report')));
    await tester.pumpAndSettle();
    final other = find.byKey(const Key('report-other'));
    await tester.ensureVisible(other);
    await tester.tap(other);
    await tester.pumpAndSettle();
    final submit = find.byKey(const Key('report-submit'));
    await tester.ensureVisible(submit);
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    await tester.enterText(
      find.byKey(const Key('report-details')),
      'Ton fehlt',
    );
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(repo.reportReasons.single, (ReportReason.other, 'Ton fehlt'));
  });

  testWidgets('Like-Hinweis kommt nur einmal', (tester) async {
    await pumpWishlo(
      tester,
      feed: FakeFeedRepository(forYou: items),
      prefs: const {'like_hint_seen': true},
    );
    await tester.tap(onPage('v1', find.byKey(const Key('action-like'))));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('like-hint')), findsNothing);
  });

  testWidgets(
    'Freunde-Tab: Likes zählen für mich, Idee für Carla per Hinweis',
    (tester) async {
      final feed = FakeFeedRepository(
        forYou: items,
        friends: [
          feedItem(
            'f1',
            title: 'Leselampe',
            friendName: 'Carla',
            friendProfileId: 'p-carla',
            friendActivity: FriendActivity.liked,
          ),
        ],
      );
      await pumpWishlo(
        tester,
        feed: feed,
        friends: FakeFriendsRepository(
          people: const [
            FriendSummary(
              profileId: 'p-carla',
              name: 'Carla',
              relation: FriendRelation.friend,
            ),
          ],
        ),
      );

      await tester.tap(find.byKey(const Key('tab-friends')));
      await tester.pumpAndSettle();
      expect(find.text('Deine Likes zählen für dich'), findsOneWidget);
      await tester.tap(find.byKey(const Key('friend-pick')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('friend-p-carla')));
      await tester.pumpAndSettle();
      expect(
        find.text('Du stöberst bei Carla · deine Likes zählen für dich'),
        findsOneWidget,
      );

      await tester.tap(onPage('f1', find.byKey(const Key('action-like'))));
      await tester.pumpAndSettle();
      expect(feed.reactions.single, ('prod-f1', Reaction.like, true));
      expect(find.byKey(const Key('like-hint')), findsOneWidget);
      await tester.tap(find.text('Für Carla merken'));
      await tester.pumpAndSettle();
      expect(feed.earmarkList.single, ('prod-f1', 'p-carla', null));
      expect(find.text('Als Idee für Carla gemerkt'), findsOneWidget);
    },
  );

  testWidgets('Tab Freunde: Wünsche und Geschmack, keine einzelnen Likes', (
    tester,
  ) async {
    await pumpWishlo(
      tester,
      feed: FakeFeedRepository(
        forYou: items,
        friends: [
          feedItem(
            'f1',
            title: 'Leselampe',
            friendName: 'David',
            friendActivity: FriendActivity.wished,
          ),
          feedItem(
            'f2',
            title: 'Waffeleisen',
            friendName: 'David',
            friendActivity: FriendActivity.suggested,
            friendReason: const FitReason(
              code: 'similar_likes',
              category: 'kitchen',
              count: 3,
            ),
          ),
        ],
      ),
    );

    await tester.tap(find.byKey(const Key('tab-friends')));
    await tester.pumpAndSettle();
    expect(find.text('Leselampe'), findsOneWidget);
    // Wunsch = schenken; Likes selbst sind privat
    expect(find.text('David wünscht sich das'), findsOneWidget);
    expect(find.textContaining('gefällt das'), findsNothing);

    await tester.drag(find.byType(PageView), const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(find.text('Könnte David gefallen'), findsOneWidget);
    expect(find.text('Mag schon 3 Sachen aus Küche'), findsOneWidget);
  });

  testWidgets('Leerer Freunde-Tab führt zur Freundessuche', (tester) async {
    await pumpWishlo(tester, feed: FakeFeedRepository(forYou: items));
    await tester.tap(find.byKey(const Key('tab-friends')));
    await tester.pumpAndSettle();
    expect(
      find.text('Hier erscheinen Videos und Likes deiner Freunde.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Freunde finden'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('friend-search')), findsNothing);
    expect(find.text('Suchen'), findsOneWidget);
  });

  testWidgets('Kinderprofil: eigener Feed, ohne Kommentare und Vormerken', (
    tester,
  ) async {
    final repo = FakeFeedRepository(
      forYou: items,
      byProfile: {
        'p-ben': [feedItem('k1', title: 'Feuerwehr')],
      },
    );
    await pumpWishlo(
      tester,
      feed: repo,
      profiles: FakeProfileRepository(
        MyProfiles(main: mainProfile(), children: [childProfile()]),
      ),
      prefs: {'active_profile_id': 'p-ben'},
    );

    expect(find.text('Feuerwehr'), findsOneWidget);
    expect(repo.fetchCalls.first.profileId, 'p-ben');
    expect(find.byKey(const Key('action-comments')), findsNothing);
    // Liken geht auch für das Kind
    await tester.tap(find.byKey(const Key('action-like')));
    await tester.pumpAndSettle();
    expect(repo.reactions.single.$2, Reaction.like);

    await tester.tap(find.byKey(const Key('action-gift')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('action-owned')), findsOneWidget);
    expect(find.byKey(const Key('action-earmark')), findsNothing);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('kid-mode-frame')), findsOneWidget);
  });

  testWidgets('Kommentare: lesen, antworten, melden; Zähler im Feed', (
    tester,
  ) async {
    final comments = FakeCommentsRepository([
      Comment(
        id: 'c1',
        body: 'Welche Mühle nutzt du?',
        createdAt: DateTime.now().subtract(const Duration(hours: 2)),
        authorProfileId: 'p-carla',
        authorName: 'Carla',
      ),
      Comment(
        id: 'c2',
        parentId: 'c1',
        body: 'Eine Handmühle!',
        createdAt: DateTime.now().subtract(const Duration(hours: 1)),
        authorProfileId: 'p-eva',
        authorName: 'Eva',
        byCreator: true,
      ),
    ]);
    final repo = FakeFeedRepository(forYou: items);
    await pumpWishlo(tester, feed: repo, comments: comments);

    await tester.tap(onPage('v1', find.byKey(const Key('action-comments'))));
    await tester.pumpAndSettle();
    expect(find.text('Welche Mühle nutzt du?'), findsOneWidget);
    expect(find.text('Eine Handmühle!'), findsOneWidget);
    expect(find.text('Creator'), findsOneWidget);
    expect(find.text('vor 2 Std.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('reply-c1')));
    await tester.pumpAndSettle();
    expect(find.text('Antwort an Carla'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('comment-input')), 'Danke!');
    await tester.pump();
    await tester.tap(find.byKey(const Key('comment-send')));
    await tester.pumpAndSettle();
    expect(find.text('Danke!'), findsOneWidget);
    expect(comments.comments.last.parentId, 'c1');

    await tester.tap(find.byKey(const Key('comment-menu-c2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Melden').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('report-offensive')));
    await tester.pumpAndSettle();
    expect(find.text('Eine Handmühle!'), findsNothing);
    expect(repo.reports.single, (ReportTarget.comment, 'c2'));

    // Sheet schließen: Zähler im Feed ist aktuell (2 sichtbar)
    Navigator.of(tester.element(find.byKey(const Key('comment-input')))).pop();
    await tester.pumpAndSettle();
    expect(
      onPage(
        'v1',
        find.descendant(
          of: find.byKey(const Key('action-comments')),
          matching: find.text('2'),
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Merken: sofort gespeichert, danach Ordner anlegen', (
    tester,
  ) async {
    final repo = FakeFeedRepository(forYou: items);
    await pumpWishlo(tester, feed: repo);

    await tester.tap(onPage('v1', find.byKey(const Key('action-more'))));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-save')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Gespeichert'), findsOneWidget);
    expect(repo.saves.single, ('v1', true, null));

    await tester.pumpAndSettle();
    await tester.tap(find.text('Ordner wählen'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('folder-name')),
      'Ideen für Papa',
    );
    await tester.tap(find.byKey(const Key('folder-create')));
    await tester.pumpAndSettle();
    expect(repo.saves.last, ('v1', true, 'f-1'));
    expect(find.text('In „Ideen für Papa“ gespeichert'), findsOneWidget);
  });

  testWidgets('Für jemanden vormerken: Freund oder freier Name', (
    tester,
  ) async {
    final repo = FakeFeedRepository(forYou: items);
    final search = FakeSearchRepository(
      fits: {
        'p-carla': const GiftFit(
          verdict: FitVerdict.good,
          name: 'Carla',
          reasons: [FitReason(code: 'interest', category: 'kitchen')],
        ),
      },
    );
    await pumpWishlo(
      tester,
      feed: repo,
      search: search,
      friends: FakeFriendsRepository(
        people: const [
          FriendSummary(
            profileId: 'p-carla',
            name: 'Carla',
            relation: FriendRelation.friend,
          ),
        ],
      ),
    );

    await tester.tap(onPage('v1', find.byKey(const Key('action-gift'))));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('action-earmark')));
    await tester.pumpAndSettle();
    expect(find.text('Nur du siehst deine Ideen.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('earmark-friend-p-carla')));
    await tester.pumpAndSettle();
    // Erst die Einschätzung, dann vormerken
    expect(find.byKey(const Key('fit-good')), findsOneWidget);
    expect(find.text('Könnte Carla gut gefallen'), findsOneWidget);
    expect(find.text('· Küche gehört zu den Interessen'), findsOneWidget);
    await tester.tap(find.byKey(const Key('earmark-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Als Idee für Carla gemerkt'), findsOneWidget);
    expect(search.fitCalls.single, ('prod-v1', 'p-carla'));
    expect(repo.earmarkList.single, ('prod-v1', 'p-carla', null));
    await tester.pump(const Duration(seconds: 5)); // Snackbar weg
    await tester.pumpAndSettle();

    await tester.tap(onPage('v1', find.byKey(const Key('action-gift'))));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('action-earmark')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('earmark-friend-p-carla')), findsNothing);
    await tester.enterText(find.byKey(const Key('earmark-label')), 'Mama');
    await tester.tap(find.byKey(const Key('earmark-save')));
    await tester.pumpAndSettle();
    expect(repo.earmarkList.last, ('prod-v1', null, 'Mama'));
  });
}
