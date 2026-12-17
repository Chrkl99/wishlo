import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/profile_repository.dart';

part 'traits_controller.g.dart';

/// Steckbrief eines Profils (nur für seine Pfleger lesbar).
@riverpod
Future<Set<String>> profileTraits(Ref ref, String profileId) =>
    ref.watch(profileRepositoryProvider).fetchTraits(profileId);

/// Entdecken direkt mit dieser Person öffnen (Tab "Freunde"), z. B. aus dem
/// Profil von Mama. Der Feed liest den Wert einmal und setzt ihn zurück.
@Riverpod(keepAlive: true)
class FeedFocus extends _$FeedFocus {
  @override
  String? build() => null;

  void focus(String profileId) => state = profileId;

  void clear() => state = null;
}
