import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/prices_repository.dart';
import '../domain/offer.dart';
import '../domain/video_price.dart';

part 'prices_controller.g.dart';

/// Angebote eines Produkts ("Preise vergleichen").
@riverpod
Future<OfferList> productOffers(Ref ref, String productId) =>
    ref.watch(pricesRepositoryProvider).offers(productId);

/// Alle Shop-Links eines Videos mit aktuellem Preis ("Weitere Shops").
@riverpod
Future<List<VideoPrice>> videoPrices(Ref ref, String videoId) =>
    ref.watch(pricesRepositoryProvider).videoPrices(videoId);
