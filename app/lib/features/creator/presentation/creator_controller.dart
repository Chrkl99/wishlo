import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/errors/app_failure.dart';
import '../../auth/data/auth_repository.dart';
import '../data/creator_repository.dart';
import '../domain/creator_earnings.dart';
import '../domain/creator_status.dart';

part 'creator_controller.g.dart';

/// Eigener Creator-Status; nach dem Bewerben neu geladen.
@Riverpod(keepAlive: true)
class CreatorStatusController extends _$CreatorStatusController {
  @override
  Future<CreatorStatus> build() async {
    if (!ref.watch(isSignedInProvider)) throw const AppFailure.notSignedIn();
    return ref.watch(creatorRepositoryProvider).myStatus();
  }

  Future<void> apply(CreatorApplication application) async {
    await ref.read(creatorRepositoryProvider).apply(application);
    await reload();
  }

  Future<void> reload() async {
    state = await AsyncValue.guard(
      () => ref.read(creatorRepositoryProvider).myStatus(),
    );
  }
}

/// Upload-Knopf sichtbar? Nur angenommene Creator und das Wishlo-Team.
/// Solange der Status lädt oder fehlt: nein (das Backend prüft ohnehin).
@Riverpod(keepAlive: true)
bool canUpload(Ref ref) =>
    ref.watch(creatorStatusControllerProvider).value?.canUpload ?? false;

/// Einnahmen-Dashboard des Creators.
@riverpod
Future<CreatorEarnings> creatorEarnings(Ref ref) =>
    ref.watch(creatorRepositoryProvider).earnings();
