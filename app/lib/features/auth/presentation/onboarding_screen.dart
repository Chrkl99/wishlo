import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/generated/app_localizations.dart';

/// Platzhalter für das Onboarding (Meilenstein 2: Name, Geburtstag, Interessen).
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(appBar: AppBar(title: Text(l10n.onboardingTitle)));
  }
}
