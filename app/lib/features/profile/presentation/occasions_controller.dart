import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/friends_repository.dart';
import '../data/profile_repository.dart';
import '../domain/birthday.dart';
import '../domain/person_occasion.dart';
import 'my_profiles_controller.dart';

part 'occasions_controller.g.dart';

/// Anstehende Anlässe (Geburtstage der Freunde + eigene), nächste zuerst.
@riverpod
class OccasionsController extends _$OccasionsController {
  @override
  Future<List<PersonOccasion>> build() async {
    final me = await ref.watch(myProfilesControllerProvider.future);
    final all = await ref
        .watch(friendsRepositoryProvider)
        .occasions(me.main.id);
    return sortByNext(all, DateTime.now());
  }

  FriendsRepository get _repo => ref.read(friendsRepositoryProvider);

  Future<void> add({
    required String name,
    required String title,
    required Birthday date,
    String? profileId,
    bool yearly = true,
    int? year,
  }) async {
    // Jemand ohne App bekommt gleich ein eigenes Profil (z. B. Mama).
    if (profileId == null) {
      final c = await ref
          .read(profileRepositoryProvider)
          .createContact(name: name);
      profileId = c.id;
      await ref.read(myProfilesControllerProvider.notifier).reload();
    }
    await _repo.addOccasion(
      name: name,
      title: title,
      date: date,
      profileId: profileId,
      yearly: yearly,
      year: year,
    );
    ref.invalidateSelf();
  }

  Future<void> remove(String id) async {
    await _repo.removeOccasion(id);
    ref.invalidateSelf();
  }
}
