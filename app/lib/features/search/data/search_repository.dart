import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../feed/domain/feed_item.dart';
import '../domain/search_models.dart';

part 'search_repository.g.dart';

/// Suche, Produktseite, Einschätzung "Könnte das passen?", Zufriedenheit
/// und Vormerkungen. Sichtbarkeit prüft immer das Backend.
abstract interface class SearchRepository {
  Future<List<PersonHit>> people(String query);
  Future<List<GiftHit>> gifts(String query);
  Future<List<VideoHit>> videos(String query);

  Future<ProductPage> productPage({
    required String productId,
    required String profileId,
  });

  /// Wunsch oder "Hab ich" direkt am Produkt (ohne Video).
  Future<void> setProductReaction({
    required String profileId,
    required String productId,
    required Reaction reaction,
    required bool on,
  });

  Future<GiftFit> giftFit({
    required String productId,
    required String forProfileId,
  });

  /// `null` nimmt die Bewertung zurück. [comment]: ein kurzer Satz.
  Future<void> rateOwned({
    required String profileId,
    required String productId,
    Satisfaction? rating,
    String? comment,
  });

  Future<List<MyEarmark>> myEarmarks();

  /// Weitere Geschenkideen für eine Person (nicht auf ihrer Wunschliste).
  Future<List<GiftSuggestion>> suggestions(String profileId);
  Future<void> linkEarmark({
    required String earmarkId,
    required String profileId,
  });

  /// Idee als verschenkt markieren; liefert die Rückfrage "Hat es gefallen?".
  Future<String> markGiven(String earmarkId);

  /// Offene Rückfragen für mich und meine Profile ohne App.
  Future<List<GiftFeedbackRequest>> feedbackRequests();

  /// [rating] null: nicht bekommen / verwerfen.
  Future<void> answerFeedback(
    String requestId, {
    Satisfaction? rating,
    String? comment,
  });
}

class SupabaseSearchRepository implements SearchRepository {
  SupabaseSearchRepository(this._client);

  final SupabaseClient _client;

  Future<List<T>> _rows<T>(
    String fn,
    Map<String, dynamic> params,
    T Function(Map<String, dynamic>) map,
  ) => guard(() async {
    final rows = await _client.rpc<List<dynamic>>(fn, params: params);
    return [for (final r in rows) map(r as Map<String, dynamic>)];
  });

  @override
  Future<List<PersonHit>> people(String query) =>
      _rows('search_people', {'p_query': query}, PersonHit.fromJson);

  @override
  Future<List<GiftHit>> gifts(String query) =>
      _rows('search_gifts', {'p_query': query}, GiftHit.fromJson);

  @override
  Future<List<VideoHit>> videos(String query) =>
      _rows('search_videos', {'p_query': query}, VideoHit.fromJson);

  @override
  Future<ProductPage> productPage({
    required String productId,
    required String profileId,
  }) => guard(() async {
    final json = await _client.rpc<Map<String, dynamic>>(
      'get_product_page',
      params: {'p_product_id': productId, 'p_profile_id': profileId},
    );
    return ProductPage.fromJson(json);
  });

  @override
  Future<void> setProductReaction({
    required String profileId,
    required String productId,
    required Reaction reaction,
    required bool on,
  }) => guard(() async {
    if (on) {
      await _client
          .from('reactions')
          .upsert(
            {
              'profile_id': profileId,
              'product_id': productId,
              'type': reaction.dbValue,
            },
            onConflict: 'profile_id,product_id,type',
            ignoreDuplicates: true,
          );
    } else {
      await _client
          .from('reactions')
          .delete()
          .eq('profile_id', profileId)
          .eq('product_id', productId)
          .eq('type', reaction.dbValue);
    }
  });

  @override
  Future<GiftFit> giftFit({
    required String productId,
    required String forProfileId,
  }) => guard(() async {
    final json = await _client.rpc<Map<String, dynamic>>(
      'get_gift_fit',
      params: {'p_product_id': productId, 'p_for_profile_id': forProfileId},
    );
    return GiftFit.fromJson(json);
  });

  @override
  Future<void> rateOwned({
    required String profileId,
    required String productId,
    Satisfaction? rating,
    String? comment,
  }) => guard(
    () => _client.rpc<void>(
      'rate_owned',
      params: {
        'p_profile_id': profileId,
        'p_product_id': productId,
        'p_rating': rating?.dbValue,
        'p_comment': comment?.trim().isEmpty ?? true ? null : comment!.trim(),
      },
    ),
  );

  @override
  Future<List<GiftSuggestion>> suggestions(String profileId) => guard(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'get_gift_suggestions',
      params: {'p_for_profile_id': profileId},
    );
    return [
      for (final r in rows.cast<Map<String, dynamic>>())
        GiftSuggestion(
          gift: GiftHit.fromJson(r),
          verdict: FitVerdict.fromDb(r['verdict'] as String?),
          reasons: [
            for (final x in (r['reasons'] as List<dynamic>? ?? const []))
              FitReason.fromJson(x as Map<String, dynamic>),
          ],
        ),
    ];
  });

  @override
  Future<List<MyEarmark>> myEarmarks() => guard(() async {
    final rows = await _client.rpc<List<dynamic>>('get_my_earmarks');
    return [
      for (final r in rows) MyEarmark.fromJson(r as Map<String, dynamic>),
    ];
  });

  @override
  Future<String> markGiven(String earmarkId) => guard(
    () => _client.rpc<String>(
      'mark_gift_given',
      params: {'p_earmark_id': earmarkId},
    ),
  );

  @override
  Future<List<GiftFeedbackRequest>> feedbackRequests() => guard(() async {
    final rows = await _client.rpc<List<dynamic>>('get_gift_feedback_requests');
    return [
      for (final r in rows)
        GiftFeedbackRequest.fromJson(r as Map<String, dynamic>),
    ];
  });

  @override
  Future<void> answerFeedback(
    String requestId, {
    Satisfaction? rating,
    String? comment,
  }) => guard(
    () => _client.rpc<void>(
      'answer_gift_feedback',
      params: {
        'p_id': requestId,
        'p_rating': rating?.dbValue,
        'p_comment': comment,
      },
    ),
  );

  @override
  Future<void> linkEarmark({
    required String earmarkId,
    required String profileId,
  }) => guard(
    () => _client.rpc<void>(
      'link_earmark',
      params: {'p_earmark_id': earmarkId, 'p_profile_id': profileId},
    ),
  );
}

@Riverpod(keepAlive: true)
SearchRepository searchRepository(Ref ref) =>
    SupabaseSearchRepository(ref.watch(supabaseClientProvider));
