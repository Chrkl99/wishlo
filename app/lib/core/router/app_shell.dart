import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/chat/presentation/chat_controller.dart';
import '../../features/profile/presentation/my_profiles_controller.dart';
import '../../features/profile/presentation/widgets/kid_mode_frame.dart';
import '../analytics/analytics_consent_gate.dart';
import '../i18n/generated/app_localizations.dart';
import '../push/push_service.dart';

/// Grundgerüst mit unterer Navigation (Entdecken, Chats, Gruppen, Profil).
/// Hochladen steckt oben links im Entdecken-Bildschirm (＋). Einstellungen liegen hinter dem Zahnrad im Profil.
class AppShell extends ConsumerWidget {
  const AppShell({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // Push-Gerät anmelden, sobald jemand eingeloggt ist
    ref.watch(pushRegistrationProvider);
    final kid = ref.watch(activeProfileProvider)?.isChild ?? false;
    final unread = kid ? 0 : ref.watch(unreadChatsProvider);
    return Scaffold(
      body: AnalyticsConsentGate(child: KidModeFrame(child: shell)),
      // Feine Linie statt Schatten über der unteren Leiste
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: (index) => shell.goBranch(
            index,
            initialLocation: index == shell.currentIndex,
          ),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.explore_outlined),
              selectedIcon: const Icon(Icons.explore),
              label: l10n.navFeed,
            ),
            NavigationDestination(
              key: const Key('nav-chats'),
              icon: Badge(
                isLabelVisible: unread > 0,
                label: Text('$unread'),
                child: const Icon(Icons.chat_bubble_outline_rounded),
              ),
              selectedIcon: Badge(
                isLabelVisible: unread > 0,
                label: Text('$unread'),
                child: const Icon(Icons.chat_bubble_rounded),
              ),
              label: l10n.navChats,
            ),
            NavigationDestination(
              key: const Key('nav-groups'),
              icon: const Icon(Icons.diversity_3_outlined),
              selectedIcon: const Icon(Icons.diversity_3),
              label: l10n.navGroups,
            ),
            NavigationDestination(
              key: const Key('nav-profile'),
              icon: const Icon(Icons.person_outline_rounded),
              selectedIcon: const Icon(Icons.person_rounded),
              label: l10n.navProfile,
            ),
          ],
        ),
      ),
    );
  }
}
