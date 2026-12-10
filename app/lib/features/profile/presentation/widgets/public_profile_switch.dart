import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure_message.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../wishlist/presentation/wishlist_controller.dart';
import '../../data/profile_repository.dart';
import '../../domain/profile.dart';
import '../my_profiles_controller.dart';

/// Schalter "Öffentliches Profil" (nur Hauptprofil; Kinder nie öffentlich).
class PublicProfileSwitch extends ConsumerStatefulWidget {
  const PublicProfileSwitch({super.key});

  @override
  ConsumerState<PublicProfileSwitch> createState() =>
      _PublicProfileSwitchState();
}

class _PublicProfileSwitchState extends ConsumerState<PublicProfileSwitch> {
  bool? _pending;

  Future<void> _set(Profile me, bool on) async {
    setState(() => _pending = on);
    try {
      await ref
          .read(profileRepositoryProvider)
          .updateProfile(
            me.copyWith(
              visibility: on
                  ? ProfileVisibility.public
                  : ProfileVisibility.friends,
            ),
          );
      await ref.read(myProfilesControllerProvider.notifier).reload();
      ref.invalidate(profileOverviewProvider(me.id));
    } catch (e) {
      if (mounted) showFailure(context, e);
    } finally {
      if (mounted) setState(() => _pending = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(myProfilesControllerProvider).value?.main;
    if (me == null || me.isChild) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final on = _pending ?? me.visibility == ProfileVisibility.public;
    return SwitchListTile(
      key: const Key('profile-public'),
      secondary: Icon(on ? Icons.public : Icons.lock_outline),
      title: Text(l10n.profilePublicTitle),
      subtitle: Text(on ? l10n.profilePublicOn : l10n.profilePublicOff),
      value: on,
      onChanged: _pending == null ? (on) => _set(me, on) : null,
    );
  }
}
