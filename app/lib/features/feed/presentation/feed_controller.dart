import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/analytics/analytics.dart';
import '../../profile/presentation/my_profiles_controller.dart';
import '../data/feed_repository.dart';
import '../domain/feed_item.dart';
import '../domain/price_band.dart';

part 'feed_controller.g.dart';

class FeedState {
  const FeedState({
    required this.items,
    this.hasMore = true,
    this.loadingMore = false,
  });

  final List<FeedItem> items;
  final bool hasMore;
  final bool loadingMore;

  FeedState copyWith({
    List<FeedItem>? items,
    bool? hasMore,
    bool? loadingMore,
  }) => FeedState(
    items: items ?? this.items,
    hasMore: hasMore ?? this.hasMore,
    loadingMore: loadingMore ?? this.loadingMore,
  );
}

/// Feed eines Profils in einem Tab. Lädt seitenweise nach und schließt
/// bereits gezeigte Videos aus. Reaktionen werden sofort angezeigt und bei
/// einem Fehler zurückgenommen.
@riverpod
class FeedController extends _$FeedController {
  static const pageSize = 8;

  /// Ab dieser Restanzahl wird nachgeladen.
  static const prefetchThreshold = 3;

  /// [friendId]: im Tab "Freunde" nur, was diesem Freund gefällt.
  @override
  Future<FeedState> build(
    String profileId,
    FeedTab tab, {
    String? friendId,
    FriendFeedMode? friendMode,
  }) async {
    final items = await _repo.fetch(
      profileId: profileId,
      tab: tab,
      limit: pageSize,
      friendId: friendId,
      budget: ref.watch(feedBudgetProvider),
      friendMode: friendMode,
    );
    return FeedState(items: items, hasMore: items.length == pageSize);
  }

  FeedRepository get _repo => ref.read(feedRepositoryProvider);

  /// Beim Wischen aufrufen; lädt nach, wenn das Ende näher kommt.
  Future<void> onPageShown(int index) async {
    final current = state.value;
    if (current == null ||
        !current.hasMore ||
        current.loadingMore ||
        index < current.items.length - prefetchThreshold) {
      return;
    }
    state = AsyncData(current.copyWith(loadingMore: true));
    try {
      final more = await _repo.fetch(
        profileId: profileId,
        tab: tab,
        limit: pageSize,
        exclude: [for (final i in current.items) i.videoId],
        friendId: friendId,
        budget: ref.read(feedBudgetProvider),
        friendMode: friendMode,
      );
      final latest = state.value ?? current;
      final known = {for (final i in latest.items) i.videoId};
      state = AsyncData(
        latest.copyWith(
          items: [
            ...latest.items,
            ...more.where((i) => !known.contains(i.videoId)),
          ],
          hasMore: more.length == pageSize,
          loadingMore: false,
        ),
      );
    } catch (_) {
      final latest = state.value ?? current;
      state = AsyncData(latest.copyWith(loadingMore: false));
    }
  }

  FeedItem? item(String videoId) {
    for (final i in state.value?.items ?? const <FeedItem>[]) {
      if (i.videoId == videoId) return i;
    }
    return null;
  }

  void _replace(String videoId, FeedItem Function(FeedItem) change) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        items: [
          for (final i in current.items) i.videoId == videoId ? change(i) : i,
        ],
      ),
    );
  }

  void removeItem(String videoId) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        items: current.items.where((i) => i.videoId != videoId).toList(),
      ),
    );
  }

  /// Nach negativer "Hab ich schon"-Rückmeldung: kommende Videos derselben
  /// Kategorie oder Marke aus dem geladenen Feed nehmen (das aktuelle bleibt).
  void dropSimilar(FeedItem item) {
    final current = state.value;
    if (current == null) return;
    final at = current.items.indexWhere((i) => i.videoId == item.videoId);
    state = AsyncData(
      current.copyWith(
        items: [
          for (final (n, i) in current.items.indexed)
            if (n <= at ||
                (i.categorySlug != item.categorySlug &&
                    (item.productBrand == null ||
                        i.productBrand != item.productBrand)))
              i,
        ],
      ),
    );
  }

  /// Optimistisch ändern; bei Fehler alten Stand zurück und Fehler weitergeben.
  Future<void> _optimistic(
    String videoId,
    FeedItem Function(FeedItem) change,
    Future<void> Function(FeedItem before) action,
  ) async {
    final before = item(videoId);
    if (before == null) return;
    _replace(videoId, change);
    try {
      await action(before);
    } catch (_) {
      _replace(videoId, (_) => before);
      rethrow;
    }
  }

  Future<void> setReaction(String videoId, Reaction reaction, bool on) =>
      _optimistic(
        videoId,
        (i) => i.withReaction(reaction, on: on),
        (before) => _repo.setReaction(
          profileId: profileId,
          item: before,
          reaction: reaction,
          on: on,
        ),
      );

  Future<void> toggleLike(String videoId) {
    final current = item(videoId);
    if (current == null) return Future.value();
    if (!current.liked) {
      ref.read(analyticsProvider).capture(AnalyticsEvent.videoLiked);
    }
    return setReaction(videoId, Reaction.like, !current.liked);
  }

  /// "Wünsch ich mir": kommt ins Wunschprofil (unabhängig vom Like).
  Future<void> toggleWish(String videoId) {
    final current = item(videoId);
    if (current == null) return Future.value();
    return setReaction(videoId, Reaction.wish, !current.wished);
  }

  /// "Nicht mein Ding": Video verschwindet sofort aus dem Feed.
  Future<void> notInterested(String videoId) async {
    final before = item(videoId);
    if (before == null) return;
    final index = state.value!.items.indexOf(before);
    removeItem(videoId);
    try {
      await _repo.setReaction(
        profileId: profileId,
        item: before,
        reaction: Reaction.notInterested,
        on: true,
      );
    } catch (_) {
      final current = state.value;
      if (current != null) {
        final items = [...current.items]
          ..insert(index.clamp(0, current.items.length), before);
        state = AsyncData(current.copyWith(items: items));
      }
      rethrow;
    }
  }

  Future<void> setSaved(String videoId, bool on, {String? folderId}) =>
      _optimistic(
        videoId,
        (i) => i.copyWith(saved: on),
        (_) => _repo.setSaved(
          profileId: profileId,
          videoId: videoId,
          on: on,
          folderId: folderId,
        ),
      );

  void setEarmarked(String videoId, bool on) =>
      _replace(videoId, (i) => i.copyWith(earmarked: on));

  void setCommentCount(String videoId, int count) =>
      _replace(videoId, (i) => i.copyWith(commentCount: count));

  /// Signale fürs Ranking (Sehdauer, zu Ende gesehen, schnell weggewischt);
  /// Fehler sind hier egal.
  void recordView(String videoId, Duration watched, {required bool completed}) {
    if (!ref.mounted || watched < const Duration(milliseconds: 300)) return;
    unawaited(
      _repo
          .recordView(
            profileId: profileId,
            videoId: videoId,
            watchMs: watched.inMilliseconds,
            completed: completed,
            // Persönliche Sehhistorie nur mit Einwilligung; anonyme Zähler je
            // Video (Qualitätswert fürs Ranking) immer.
            personal: ref.read(analyticsConsentProvider) ?? false,
          )
          .catchError((_) {}),
    );
  }

  void recordShare(String videoId) {
    if (!ref.mounted) return;
    unawaited(
      _repo
          .recordShare(profileId: profileId, videoId: videoId)
          .catchError((_) {}),
    );
  }
}

/// Budget-Filter im Feed (gilt für alle Tabs; leer = alle Preise).
/// Videos ohne aktuellen Preis fallen bei aktivem Filter heraus.
@Riverpod(keepAlive: true)
class FeedBudget extends _$FeedBudget {
  @override
  Set<PriceBand> build() => const {};

  void toggle(PriceBand band) => state = state.contains(band)
      ? ({...state}..remove(band))
      : {...state, band};

  void clear() => state = const {};
}

/// Ob der Ton im Feed an ist (gilt für alle Videos).
@Riverpod(keepAlive: true)
class FeedMuted extends _$FeedMuted {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

/// Ordner für "Gespeichert".
@riverpod
Future<List<SaveFolder>> saveFolders(Ref ref, String profileId) =>
    ref.watch(feedRepositoryProvider).folders(profileId);

/// Vormerkungen des Hauptprofils für ein Produkt.
@riverpod
Future<List<Earmark>> productEarmarks(Ref ref, String productId) async {
  final me = await ref.watch(myProfilesControllerProvider.future);
  return ref
      .watch(feedRepositoryProvider)
      .earmarks(mainProfileId: me.main.id, productId: productId);
}
