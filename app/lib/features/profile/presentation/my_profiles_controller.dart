import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/storage/preferences.dart';
import '../../auth/data/auth_repository.dart';
import '../data/profile_repository.dart';
import '../domain/profile.dart';

part 'my_profiles_controller.g.dart';

/// Hauptprofil + Kinderprofile des angemeldeten Kontos.
@Riverpod(keepAlive: true)
class MyProfilesController extends _$MyProfilesController {
  @override
  Future<MyProfiles> build() async {
    final signedIn = ref.watch(isSignedInProvider);
    if (!signedIn) throw const AppFailure.notSignedIn();
    return ref.watch(profileRepositoryProvider).fetchMyProfiles();
  }

  Future<void> reload() async {
    state = await AsyncValue.guard(
      () => ref.read(profileRepositoryProvider).fetchMyProfiles(),
    );
  }
}

/// Aktives Profil für Likes im Feed (Profilwechsel). Bleibt über Neustarts
/// erhalten; fällt auf das Hauptprofil zurück, wenn das Kind nicht mehr existiert.
@Riverpod(keepAlive: true)
class ActiveProfileId extends _$ActiveProfileId {
  static const _key = 'active_profile_id';

  @override
  String? build() => ref.watch(sharedPreferencesProvider).getString(_key);

  Future<void> select(String profileId) async {
    state = profileId;
    await ref.read(sharedPreferencesProvider).setString(_key, profileId);
  }

  Future<void> reset() async {
    state = null;
    await ref.read(sharedPreferencesProvider).remove(_key);
  }
}

@Riverpod(keepAlive: true)
Profile? activeProfile(Ref ref) {
  final profiles = ref.watch(myProfilesControllerProvider).value;
  if (profiles == null) return null;
  return profiles.byId(ref.watch(activeProfileIdProvider)) ?? profiles.main;
}
