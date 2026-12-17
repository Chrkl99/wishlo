import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/analytics/analytics.dart';
import '../../../core/errors/app_failure_message.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/push/push_service.dart';
import '../../../core/router/app_routes.dart';
import '../../auth/data/auth_repository.dart';
import '../../creator/presentation/creator_card.dart';
import '../../profile/presentation/my_profiles_controller.dart';
import '../../profile/presentation/widgets/public_profile_switch.dart';
import '../data/account_repository.dart';
import '../data/export_sharer.dart';

/// Einstellungen: Öffentliches Profil, Blockierte, Datenschutz (Analyse, Export, Moderation),
/// Abmelden, Konto löschen.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  var _exporting = false;

  Future<void> _export() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _exporting = true);
    try {
      final json = await ref.read(accountRepositoryProvider).exportData();
      await ref.read(exportSharerProvider)(json, l10n.settingsExportSubject);
    } catch (e) {
      if (mounted) showFailure(context, e);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final consent = ref.watch(analyticsConsentProvider) ?? false;
    Widget header(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(
        text,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        children: [
          header(l10n.settingsProfileSection),
          ListTile(
            key: const Key('edit-profile'),
            leading: const Icon(Icons.edit_outlined),
            title: Text(l10n.profileEdit),
            subtitle: Text(l10n.settingsEditProfileHint),
            onTap: () => context.push(AppRoutes.editProfile),
          ),
          const PublicProfileSwitch(),
          // Creator: bewerben, Stand der Bewerbung, Einnahmen
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: CreatorCard(),
          ),
          ListTile(
            key: const Key('open-blocked'),
            leading: const Icon(Icons.block),
            title: Text(l10n.settingsBlocked),
            onTap: () => context.push(AppRoutes.blocked),
          ),
          header(l10n.settingsPrivacySection),
          SwitchListTile(
            key: const Key('analytics-consent'),
            secondary: const Icon(Icons.insights_outlined),
            title: Text(l10n.settingsAnalytics),
            subtitle: Text(l10n.settingsAnalyticsHint),
            value: consent,
            onChanged: (v) =>
                ref.read(analyticsConsentProvider.notifier).set(v),
          ),
          ListTile(
            key: const Key('export-data'),
            leading: _exporting
                ? const SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download_outlined),
            title: Text(l10n.settingsExport),
            subtitle: Text(l10n.settingsExportHint),
            enabled: !_exporting,
            onTap: _export,
          ),
          ListTile(
            key: const Key('open-moderation'),
            leading: const Icon(Icons.gavel_outlined),
            title: Text(l10n.settingsModeration),
            onTap: () => context.push(AppRoutes.moderation),
          ),
          ListTile(
            key: const Key('open-my-reports'),
            leading: const Icon(Icons.flag_outlined),
            title: Text(l10n.settingsMyReports),
            subtitle: Text(l10n.settingsMyReportsHint),
            onTap: () => context.push(AppRoutes.myReports),
          ),
          header(l10n.settingsAccountSection),
          ListTile(
            key: const Key('sign-out'),
            leading: const Icon(Icons.logout),
            title: Text(l10n.settingsSignOut),
            onTap: () async {
              try {
                // Gerät soll danach keine Pushes dieses Kontos mehr bekommen
                await ref.read(pushRegistrationProvider.notifier).unregister();
                await ref.read(activeProfileIdProvider.notifier).reset();
                ref.read(analyticsProvider).reset();
                await ref.read(authRepositoryProvider).signOut();
              } catch (e) {
                if (context.mounted) showFailure(context, e);
              }
            },
          ),
          ListTile(
            key: const Key('open-delete-account'),
            leading: Icon(Icons.delete_forever, color: theme.colorScheme.error),
            title: Text(
              l10n.settingsDeleteAccount,
              style: TextStyle(color: theme.colorScheme.error),
            ),
            onTap: () => context.push(AppRoutes.deleteAccount),
          ),
        ],
      ),
    );
  }
}
