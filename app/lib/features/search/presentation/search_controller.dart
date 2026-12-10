import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/storage/preferences.dart';
import '../../feed/domain/feed_item.dart';
import '../data/search_repository.dart';
import '../domain/search_models.dart';

part 'search_controller.g.dart';

const _minQuery = 2;
const _debounce = Duration(milliseconds: 300);

String _clean(String q) => q.trim();

/// Kurz warten, damit nicht jeder Tastendruck eine Anfrage auslöst.
Future<bool> _debounced(Ref ref) async {
  var cancelled = false;
  ref.onDispose(() => cancelled = true);
  await Future<void>.delayed(_debounce);
  return !cancelled;
}

@riverpod
Future<List<PersonHit>> personSearch(Ref ref, String query) async {
  final q = _clean(query);
  if (q.replaceFirst('@', '').length < _minQuery) return const [];
  if (!await _debounced(ref)) return const [];
  return ref.watch(searchRepositoryProvider).people(q);
}

@riverpod
Future<List<GiftHit>> giftSearch(Ref ref, String query) async {
  final q = _clean(query);
  if (q.length < _minQuery) return const [];
  if (!await _debounced(ref)) return const [];
  return ref.watch(searchRepositoryProvider).gifts(q);
}

@riverpod
Future<List<VideoHit>> videoSearch(Ref ref, String query) async {
  final q = _clean(query);
  if (q.length < _minQuery) return const [];
  if (!await _debounced(ref)) return const [];
  return ref.watch(searchRepositoryProvider).videos(q);
}

/// Letzte Suchbegriffe (nur auf dem Gerät).
@Riverpod(keepAlive: true)
class RecentSearches extends _$RecentSearches {
  static const _key = 'recent_searches';
  static const max = 8;

  @override
  List<String> build() =>
      ref.watch(sharedPreferencesProvider).getStringList(_key) ?? const [];

  Future<void> add(String query) async {
    final q = _clean(query);
    if (q.length < _minQuery) return;
    state = [
      q,
      ...state.where((s) => s.toLowerCase() != q.toLowerCase()),
    ].take(max).toList();
    await ref.read(sharedPreferencesProvider).setStringList(_key, state);
  }

  Future<void> clear() async {
    state = const [];
    await ref.read(sharedPreferencesProvider).remove(_key);
  }
}

/// Produktseite für ein Profil (eigenes oder Kind). Reaktionen sofort
/// anzeigen, bei Fehler zurücknehmen.
@riverpod
class ProductPageController extends _$ProductPageController {
  @override
  Future<ProductPage> build(String productId, String profileId) => ref
      .watch(searchRepositoryProvider)
      .productPage(productId: productId, profileId: profileId);

  SearchRepository get _repo => ref.read(searchRepositoryProvider);

  Future<void> _optimistic(
    ProductPage Function(ProductPage) change,
    Future<void> Function() action,
  ) async {
    final before = state.value;
    if (before == null) return;
    state = AsyncData(change(before));
    try {
      await action();
    } catch (_) {
      state = AsyncData(before);
      rethrow;
    }
  }

  /// "Wünsch ich mir" (`liked` = steht auf der Wunschliste).
  Future<void> setLiked(bool on) => _optimistic(
    (p) => p.copyWith(liked: on, owned: on ? false : null),
    () => _repo.setProductReaction(
      profileId: profileId,
      productId: productId,
      reaction: Reaction.wish,
      on: on,
    ),
  );

  Future<void> setOwned(bool on) => _optimistic(
    (p) =>
        p.copyWith(owned: on, liked: on ? false : null, clearSatisfaction: !on),
    () => _repo.setProductReaction(
      profileId: profileId,
      productId: productId,
      reaction: Reaction.owned,
      on: on,
    ),
  );

  Future<void> rate(Satisfaction? rating) => _optimistic(
    (p) => rating == null
        ? p.copyWith(clearSatisfaction: true)
        : p.copyWith(mySatisfaction: rating),
    () => _repo.rateOwned(
      profileId: profileId,
      productId: productId,
      rating: rating,
    ),
  );

  void setEarmarked(bool on) {
    final p = state.value;
    if (p != null) state = AsyncData(p.copyWith(earmarked: on));
  }
}

@riverpod
Future<GiftFit> giftFit(Ref ref, String productId, String forProfileId) => ref
    .watch(searchRepositoryProvider)
    .giftFit(productId: productId, forProfileId: forProfileId);

@riverpod
Future<List<MyEarmark>> myEarmarks(Ref ref) =>
    ref.watch(searchRepositoryProvider).myEarmarks();

/// Weitere Ideen für eine Person (Tab "Vorschläge" im Profil).
@riverpod
Future<List<GiftSuggestion>> giftSuggestions(Ref ref, String profileId) =>
    ref.watch(searchRepositoryProvider).suggestions(profileId);

@riverpod
Future<List<SurpriseTopic>> surpriseTopics(Ref ref, String profileId) =>
    ref.watch(searchRepositoryProvider).surpriseTopics(profileId);

@riverpod
Future<List<VideoHit>> surpriseVideos(
  Ref ref,
  String profileId,
  String category,
) => ref.watch(searchRepositoryProvider).surpriseVideos(profileId, category);
