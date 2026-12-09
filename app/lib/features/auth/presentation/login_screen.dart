import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/generated/app_localizations.dart';

/// Platzhalter für die Anmeldung (Meilenstein 2: E-Mail, Apple, Google).
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.loginTitle, style: theme.textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text(l10n.loginSubtitle, style: theme.textTheme.bodyLarge),
            ],
          ),
        ),
      ),
    );
  }
}
