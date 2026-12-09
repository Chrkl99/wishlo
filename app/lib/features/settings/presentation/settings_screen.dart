import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/widgets/empty_state.dart';

/// Platzhalter für Einstellungen (Meilenstein 9: Konto löschen, Datenexport).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navSettings)),
      body: EmptyState(icon: Icons.tune, message: l10n.settingsEmpty),
    );
  }
}
