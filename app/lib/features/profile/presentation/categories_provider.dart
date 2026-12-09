import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/profile_repository.dart';

part 'categories_provider.g.dart';

/// Kategorien/Interessen aus der Datenbank (Reihenfolge laut sort_order).
@Riverpod(keepAlive: true)
Future<List<String>> categories(Ref ref) =>
    ref.watch(profileRepositoryProvider).fetchCategories();

/// Interessen eines Profils.
@riverpod
Future<Set<String>> profileInterests(Ref ref, String profileId) =>
    ref.watch(profileRepositoryProvider).fetchInterests(profileId);
