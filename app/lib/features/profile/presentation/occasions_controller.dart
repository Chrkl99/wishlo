import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/friends_repository.dart';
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
  }) async {
    await _repo.addOccasion(
      name: name,
      title: title,
      date: date,
      profileId: profileId,
    );
    ref.invalidateSelf();
  }

  Future<void> remove(String id) async {
    await _repo.removeOccasion(id);
    ref.invalidateSelf();
  }
}
