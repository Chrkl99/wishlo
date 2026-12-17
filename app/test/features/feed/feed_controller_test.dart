import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wishlo/core/analytics/analytics.dart';
import 'package:wishlo/core/errors/app_failure.dart';
import 'package:wishlo/core/storage/preferences.dart';
import 'package:wishlo/features/feed/data/feed_repository.dart';
import 'package:wishlo/features/feed/domain/feed_item.dart';
import 'package:wishlo/features/feed/presentation/feed_controller.dart';

import '../../support/feed_fakes.dart';

void main() {
  late FakeFeedRepository repo;
  late ProviderContainer container;
  late MockAnalytics analytics;
  final provider = feedControllerProvider('p-anna', FeedTab.forYou);

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'analytics_consent': false});
    prefs = await SharedPreferences.getInstance();
    analytics = MockAnalytics();
    repo = FakeFeedRepository(
      forYou: [for (var i = 0; i < 12; i++) feedItem('v$i', likes: 1)],
    );
    container = ProviderContainer(
      overrides: [
        feedRepositoryProvider.overrideWithValue(repo),
        analyticsProvider.overrideWithValue(analytics),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
  });

  Future<FeedController> load() async {
    container.listen(provider, (_, _) {});
    await container.read(provider.future);
    return container.read(provider.notifier);
  }

  test('erste Seite, Nachladen kurz vor dem Ende ohne Doppelte', () async {
    final c = await load();
    expect(container.read(provider).value!.items, hasLength(8));

    await c.onPageShown(2);
    expect(repo.fetchCalls, hasLength(1), reason: 'noch weit vom Ende');

    await c.onPageShown(5);
    final state = container.read(provider).value!;
    expect(state.items, hasLength(12));
    expect(state.hasMore, isFalse);
    expect(repo.fetchCalls.last.exclude, hasLength(8));
    expect(state.items.map((i) => i.videoId).toSet(), hasLength(12));

    await c.onPageShown(11);
    expect(repo.fetchCalls, hasLength(2), reason: 'nichts mehr da');
  });

  test('Like erscheint sofort und wird gespeichert', () async {
    final c = await load();
    await c.toggleLike('v0');
    final item = c.item('v0')!;
    expect(item.liked, isTrue);
    expect(item.likeCount, 2);
    expect(repo.reactions.single, ('prod-v0', Reaction.like, true));
    expect(analytics.events.single.$1, AnalyticsEvent.videoLiked);
  });

  test('bei Fehler wird das Like zurückgenommen', () async {
    final c = await load();
    repo.failReactionsWith = const AppFailure.network();
    await expectLater(c.toggleLike('v0'), throwsA(isA<NetworkFailure>()));
    expect(c.item('v0')!.liked, isFalse);
    expect(c.item('v0')!.likeCount, 1);
  });

  test(
    '"Nicht mein Ding" entfernt das Video, Fehler stellt es wieder her',
    () async {
      final c = await load();
      await c.notInterested('v1');
      expect(c.item('v1'), isNull);
      expect(repo.reactions.single.$2, Reaction.notInterested);

      repo.failReactionsWith = const AppFailure.network();
      await expectLater(c.notInterested('v2'), throwsA(isA<NetworkFailure>()));
      expect(container.read(provider).value!.items[1].videoId, 'v2');
    },
  );

  test('kurze Aufrufe werden nicht gemeldet', () async {
    final c = await load();
    c.recordView('v0', const Duration(milliseconds: 100), completed: false);
    c.recordView('v1', const Duration(seconds: 4), completed: false);
    await Future<void>.delayed(Duration.zero);
    expect(repo.views, [('v1', 4000)]);
  });

  test('persönliche Sehhistorie nur mit Einwilligung', () async {
    final c = await load();
    c.recordView('v1', const Duration(seconds: 4), completed: false);
    await container.read(analyticsConsentProvider.notifier).set(true);
    c.recordView('v2', const Duration(seconds: 4), completed: true);
    await Future<void>.delayed(Duration.zero);
    expect(repo.personalViews, [false, true]);
  });
}
