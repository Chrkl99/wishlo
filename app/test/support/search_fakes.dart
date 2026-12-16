import 'package:wishlo/core/errors/app_failure.dart';
import 'package:wishlo/features/feed/domain/feed_item.dart';
import 'package:wishlo/features/search/data/search_repository.dart';
import 'package:wishlo/features/search/domain/search_models.dart';

/// Suche, Produktseite und Einschätzung ohne Backend.
class FakeSearchRepository implements SearchRepository {
  FakeSearchRepository({
    this.peopleHits = const [],
    this.giftHits = const [],
    this.videoHits = const [],
    Map<String, ProductPage>? pages,
    Map<String, GiftFit>? fits,
    List<MyEarmark>? earmarks,
  }) : pages = pages ?? {},
       fits = fits ?? {},
       earmarks = earmarks ?? [];

  List<PersonHit> peopleHits;
  List<GiftHit> giftHits;
  List<VideoHit> videoHits;
  final Map<String, ProductPage> pages;

  /// Schlüssel: Profil-ID der Person.
  final Map<String, GiftFit> fits;
  final List<MyEarmark> earmarks;

  /// Schlüssel: Profil-ID der Person.
  final suggestionsByProfile = <String, List<GiftSuggestion>>{};
  final queries = <String>[];
  final reactions = <(String productId, Reaction reaction, bool on)>[];
  final ratings = <(String profileId, String productId, Satisfaction?)>[];
  final comments = <String?>[];
  final fitCalls = <(String productId, String forProfileId)>[];
  final links = <(String earmarkId, String profileId)>[];

  bool _match(String q, String text) =>
      text.toLowerCase().contains(q.toLowerCase().replaceFirst('@', ''));

  @override
  Future<List<PersonHit>> people(String query) async {
    queries.add(query);
    return [
      for (final p in peopleHits)
        if (_match(query, p.name) || _match(query, p.handle ?? '')) p,
    ];
  }

  @override
  Future<List<GiftHit>> gifts(String query) async {
    queries.add(query);
    return [
      for (final g in giftHits)
        if (_match(query, g.title)) g,
    ];
  }

  @override
  Future<List<VideoHit>> videos(String query) async {
    queries.add(query);
    return [
      for (final v in videoHits)
        if (_match(query, v.caption ?? '')) v,
    ];
  }

  @override
  Future<ProductPage> productPage({
    required String productId,
    required String profileId,
  }) async {
    final p = pages[productId];
    if (p == null) throw const AppFailure.notFound();
    return p;
  }

  @override
  Future<void> setProductReaction({
    required String profileId,
    required String productId,
    required Reaction reaction,
    required bool on,
  }) async => reactions.add((productId, reaction, on));

  @override
  Future<GiftFit> giftFit({
    required String productId,
    required String forProfileId,
  }) async {
    fitCalls.add((productId, forProfileId));
    return fits[forProfileId] ??
        const GiftFit(verdict: FitVerdict.unknown, name: '?');
  }

  @override
  Future<void> rateOwned({
    required String profileId,
    required String productId,
    Satisfaction? rating,
    String? comment,
  }) async {
    ratings.add((profileId, productId, rating));
    comments.add(comment);
  }

  @override
  Future<List<MyEarmark>> myEarmarks() async => List.of(earmarks);

  @override
  Future<void> linkEarmark({
    required String earmarkId,
    required String profileId,
  }) async => links.add((earmarkId, profileId));

  @override
  Future<List<GiftSuggestion>> suggestions(String profileId) async =>
      suggestionsByProfile[profileId] ?? const [];

  final feedback = <GiftFeedbackRequest>[];
  final answers = <(String, Satisfaction?, String?)>[];

  /// Profile, die ich pflege (dort frage ich selbst nach).
  final managedIds = <String>{};

  @override
  Future<String> markGiven(String earmarkId) async {
    final e = earmarks.firstWhere((e) => e.id == earmarkId);
    earmarks.remove(e);
    final id = 'fb-${e.id}';
    if (managedIds.contains(e.forProfileId)) {
      feedback.add(
        GiftFeedbackRequest(
          id: id,
          productId: e.productId,
          productTitle: e.productTitle,
          productImageUrl: e.productImageUrl,
          recipientProfileId: e.forProfileId!,
          recipientName: e.forName ?? '',
        ),
      );
    }
    return id;
  }

  @override
  Future<List<GiftFeedbackRequest>> feedbackRequests() async =>
      List.of(feedback);

  @override
  Future<void> answerFeedback(
    String requestId, {
    Satisfaction? rating,
    String? comment,
  }) async {
    feedback.removeWhere((f) => f.id == requestId);
    answers.add((requestId, rating, comment));
  }
}
