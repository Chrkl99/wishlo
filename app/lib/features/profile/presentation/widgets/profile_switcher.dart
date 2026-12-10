import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../../core/theme/wishlo_theme.dart';
import '../../../../core/widgets/profile_avatar.dart';
import '../my_profiles_controller.dart';

/// Avatar oben im Feed: tippen -> Profil wählen, für das gelikt wird.
class ProfileSwitcherButton extends ConsumerWidget {
  const ProfileSwitcherButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeProfileProvider);
    if (active == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return IconButton(
      key: const Key('profile-switcher'),
      tooltip: l10n.switcherOpen,
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (_) => const _SwitcherSheet(),
      ),
      icon: ProfileAvatar(
        name: active.name,
        avatarUrl: active.avatarUrl,
        avatarPreset: active.avatarPreset,
        radius: 16,
        ringColor: active.isChild
            ? WishloTheme.of(context).kidModeFrame
            : active.isContact
            ? Theme.of(context).colorScheme.tertiary
            : null,
      ),
    );
  }
}

class _SwitcherSheet extends ConsumerWidget {
  const _SwitcherSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final profiles = ref.watch(myProfilesControllerProvider).value;
    final active = ref.watch(activeProfileProvider);
    if (profiles == null) return const SizedBox.shrink();

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(
              l10n.switcherTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          for (final p in profiles.all)
            ListTile(
              key: Key('switch-to-${p.id}'),
              leading: ProfileAvatar(
                name: p.name,
                avatarUrl: p.avatarUrl,
                avatarPreset: p.avatarPreset,
                ringColor: p.isChild
                    ? WishloTheme.of(context).kidModeFrame
                    : p.isContact
                    ? Theme.of(context).colorScheme.tertiary
                    : null,
              ),
              title: Text(
                p.isContact
                    ? l10n.switcherFor(p.name)
                    : p.isChild
                    ? p.name
                    : '${p.name} (${l10n.switcherMe})',
              ),
              subtitle: p.isContact ? Text(l10n.switcherForHint(p.name)) : null,
              trailing: p.id == active?.id ? const Icon(Icons.check) : null,
              onTap: () async {
                final notifier = ref.read(activeProfileIdProvider.notifier);
                if (p.isChild || p.isContact) {
                  await notifier.select(p.id);
                } else {
                  await notifier.reset();
                }
                if (context.mounted) Navigator.of(context).pop();
              },
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
