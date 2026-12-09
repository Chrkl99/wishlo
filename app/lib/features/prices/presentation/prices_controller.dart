import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/prices_repository.dart';
import '../domain/offer.dart';

part 'prices_controller.g.dart';

/// Angebote eines Produkts ("Wo am günstigsten?").
@riverpod
Future<OfferList> productOffers(Ref ref, String productId) =>
    ref.watch(pricesRepositoryProvider).offers(productId);
