import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:wishlo/core/format/money.dart';
import 'package:wishlo/core/format/relative_time.dart';
import 'package:wishlo/core/i18n/generated/app_localizations_de.dart';
import 'package:wishlo/features/feed/domain/comment.dart';
import 'package:wishlo/features/feed/domain/feed_item.dart';
import 'package:wishlo/features/feed/domain/playback.dart';

import '../../support/feed_fakes.dart';

void main() {
  group('FeedItem', () {
    test('liest die Zeile aus get_feed', () {
      final item = FeedItem.fromJson({
        'video_id': 'v1',
        'playback_id': 'pb',
        'thumbnail_url': null,
        'duration_ms': 42000,
        'caption': 'Espresso',
        'is_ad': true,
        'category_slug': 'kitchen',
        'creator_profile_id': 'p-eva',
        'creator_name': 'Eva',
        'creator_handle': 'eva',
        'product_id': 'c1',
        'product_title': 'Siebträger',
        'price_from_cents': 12994,
        'currency': 'EUR',
        'like_count': 3,
        'comment_count': 2,
        'liked': true,
        'owned': false,
        'saved': true,
        'earmarked': false,
        'friend_name': 'David',
        'friend_activity': 'liked',
        'score': 4.2,
      });
      expect(item.duration, const Duration(seconds: 42));
      expect(item.isAd, isTrue);
      expect(item.creator.handle, 'eva');
      expect(item.priceFromCents, 12994);
      expect(item.liked && item.saved, isTrue);
      expect(item.friendActivity, FriendActivity.liked);
    });

    test(
      'Like steht für sich, Wunsch und Hab ich schon schließen sich aus',
      () {
        final item = feedItem('v1', likes: 4, liked: true);
        final wished = item.withReaction(Reaction.wish, on: true);
        expect(wished.wished && wished.liked, isTrue);
        expect(wished.likeCount, 4);

        final owned = wished.withReaction(Reaction.owned, on: true);
        expect(owned.owned, isTrue);
        expect(
          owned.wished,
          isFalse,
          reason: 'Hab ich schon ersetzt den Wunsch',
        );
        expect(owned.liked, isTrue, reason: 'Like bleibt');

        final again = owned.withReaction(Reaction.wish, on: true);
        expect(again.wished, isTrue);
        expect(again.owned, isFalse);

        final nope = again.withReaction(Reaction.notInterested, on: true);
        expect(nope.liked || nope.wished, isFalse);
        expect(nope.likeCount, 3);
      },
    );
  });

  group('Kommentare', () {
    Comment c(String id, int minute, {String? parent}) => Comment(
      id: id,
      parentId: parent,
      body: id,
      createdAt: DateTime(2026, 1, 1, 12, minute),
      authorProfileId: 'p',
      authorName: 'X',
    );

    test(
      'Threads: neueste oben, Antworten chronologisch, Waisen fallen weg',
      () {
        final threads = buildThreads([
          c('a', 1),
          c('b', 5),
          c('a2', 9, parent: 'a'),
          c('a1', 3, parent: 'a'),
          c('x1', 4, parent: 'weg'),
        ]);
        expect(threads.map((t) => t.comment.id), ['b', 'a']);
        expect(threads.last.replies.map((r) => r.id), ['a1', 'a2']);
      },
    );

    test('Like zählt nur einmal', () {
      final liked = c('a', 1).withLike(on: true);
      expect(liked.likeCount, 1);
      expect(liked.withLike(on: true).likeCount, 1);
      expect(liked.withLike(on: false).likeCount, 0);
    });
  });

  group('Wiedergabe', () {
    const config = PlaybackConfig(
      muxStreamBase: 'https://stream.mux.com',
      mockVideoUrl: 'https://example.com/test.m3u8',
    );

    test('Mux-HLS aus der Playback-ID, Seed-Videos über das Testvideo', () {
      expect(
        config.videoUrl('abc').toString(),
        'https://stream.mux.com/abc.m3u8',
      );
      expect(
        config.videoUrl('mock-playback-1').toString(),
        'https://example.com/test.m3u8',
      );
      expect(config.videoUrl(null), isNull);
    });

    test('Vorladen: aktuelle Seite, die nächsten zwei und die vorige', () {
      expect(preloadWindow(0, 10), {0, 1, 2});
      expect(preloadWindow(5, 10), {4, 5, 6, 7});
      expect(preloadWindow(9, 10), {8, 9});
      expect(preloadWindow(0, 1), {0});
      expect(preloadWindow(0, 0), isEmpty);
    });
  });

  group('Formatierung', () {
    setUp(() => Intl.defaultLocale = 'de');

    test('Cent als Euro', () {
      expect(formatCents(12994, locale: 'de'), '129,94 €');
      expect(formatCents(500, locale: 'de'), '5,00 €');
    });

    test('relative Zeit', () {
      final l10n = AppLocalizationsDe();
      final now = DateTime(2026, 12, 9, 12);
      expect(
        relativeTime(l10n, now.subtract(const Duration(seconds: 20)), now: now),
        'gerade eben',
      );
      expect(
        relativeTime(l10n, now.subtract(const Duration(minutes: 5)), now: now),
        'vor 5 Min.',
      );
      expect(
        relativeTime(l10n, now.subtract(const Duration(hours: 3)), now: now),
        'vor 3 Std.',
      );
      expect(
        relativeTime(l10n, now.subtract(const Duration(days: 1)), now: now),
        'vor 1 Tag',
      );
      expect(
        relativeTime(l10n, now.subtract(const Duration(days: 15)), now: now),
        'vor 2 Wochen',
      );
    });
  });
}
