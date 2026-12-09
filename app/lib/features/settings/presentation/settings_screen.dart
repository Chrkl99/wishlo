import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure_message.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../auth/data/auth_repository.dart';
import '../../profile/presentation/my_profiles_controller.dart';

/// Einstellungen (Meilenstein 9: Konto löschen, Datenexport).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navSettings)),
      body: ListView(
        children: [
          ListTile(
            key: const Key('sign-out'),
            leading: const Icon(Icons.logout),
            title: Text(l10n.settingsSignOut),
            onTap: () async {
              try {
                await ref.read(activeProfileIdProvider.notifier).reset();
                await ref.read(authRepositoryProvider).signOut();
              } catch (e) {
                if (context.mounted) showFailure(context, e);
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(l10n.settingsEmpty),
            enabled: false,
          ),
        ],
      ),
    );
  }
}
