import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../features/auth/data/auth_repository.dart';
import '../../features/profile/presentation/my_profiles_controller.dart';

part 'app_gate.g.dart';

/// Wohin der Router den Nutzer schickt.
enum AppGate { loading, error, signedOut, needsOnboarding, ready }

@Riverpod(keepAlive: true)
AppGate appGate(Ref ref) {
  if (!ref.watch(isSignedInProvider)) return AppGate.signedOut;
  final profiles = ref.watch(myProfilesControllerProvider);
  // Beim Neuladen den bisherigen Wert behalten (kein Sprung zum Ladebildschirm)
  final value = profiles.value;
  if (value != null) {
    return value.main.isOnboarded ? AppGate.ready : AppGate.needsOnboarding;
  }
  if (profiles.hasError) return AppGate.error;
  return AppGate.loading;
}
