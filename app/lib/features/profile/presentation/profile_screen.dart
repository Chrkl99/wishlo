import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/widgets/empty_state.dart';

/// Platzhalter für das Wunschprofil (Meilensteine 2 und 5).
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navProfile)),
      body: EmptyState(icon: Icons.favorite_border, message: l10n.profileEmpty),
    );
  }
}
