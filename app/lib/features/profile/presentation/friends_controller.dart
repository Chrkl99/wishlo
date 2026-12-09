import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/friends_repository.dart';
import '../domain/friend.dart';
import 'my_profiles_controller.dart';

part 'friends_controller.g.dart';

@riverpod
class FriendsController extends _$FriendsController {
  @override
  Future<FriendOverview> build() async {
    final me = await ref.watch(myProfilesControllerProvider.future);
    return ref.watch(friendsRepositoryProvider).fetchOverview(me.main.id);
  }

  FriendsRepository get _repo => ref.read(friendsRepositoryProvider);

  Future<void> accept(String profileId) =>
      _run(() => _repo.respond(profileId, accept: true));
  Future<void> decline(String profileId) =>
      _run(() => _repo.respond(profileId, accept: false));
  Future<void> remove(String profileId) => _run(() => _repo.remove(profileId));
  Future<void> add(String profileId) =>
      _run(() => _repo.sendRequest(profileId));

  /// Aktion ausführen, danach neu laden. Fehler gehen an die Oberfläche.
  Future<void> _run(Future<void> Function() action) async {
    await action();
    ref.invalidateSelf();
    await future;
  }
}

/// Suchergebnisse für einen Suchbegriff.
@riverpod
Future<List<FriendSummary>> friendSearch(Ref ref, String query) async {
  if (query.trim().replaceFirst('@', '').length < 2) return const [];
  // Kurz warten, damit nicht jeder Tastendruck eine Anfrage auslöst
  var cancelled = false;
  ref.onDispose(() => cancelled = true);
  await Future<void>.delayed(const Duration(milliseconds: 300));
  if (cancelled) return const [];
  return ref.watch(friendsRepositoryProvider).search(query);
}
