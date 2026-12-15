import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/chat/presentation/chat_controller.dart';
import '../../features/creator/presentation/creator_controller.dart';
import '../../features/profile/presentation/my_profiles_controller.dart';
import '../../features/profile/presentation/widgets/kid_mode_frame.dart';
import '../analytics/analytics_consent_gate.dart';
import '../i18n/generated/app_localizations.dart';
import '../push/push_service.dart';

/// Grundgerüst mit unterer Navigation (Entdecken, Teilen, Chats, Gruppen,
/// Profil). Einstellungen liegen hinter dem Zahnrad im Profil.
/// „Teilen“ (Upload) sehen nur angenommene Creator und das Wishlo-Team.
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
    final showUpload = ref.watch(canUploadProvider);
    // Index der Branches, die als Ziel unten angezeigt werden
    final branches = [0, if (showUpload) 1, 2, 3, 4];
    final selected = branches.indexOf(shell.currentIndex);
    return Scaffold(
      body: AnalyticsConsentGate(child: KidModeFrame(child: shell)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected < 0 ? 0 : selected,
        onDestinationSelected: (i) => shell.goBranch(
          branches[i],
          initialLocation: branches[i] == shell.currentIndex,
        ),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.play_circle_outline),
            selectedIcon: const Icon(Icons.play_circle),
            label: l10n.navFeed,
          ),
          if (showUpload)
            NavigationDestination(
              key: const Key('nav-upload'),
              icon: const Icon(Icons.add_circle_outline),
              selectedIcon: const Icon(Icons.add_circle),
              label: l10n.navUpload,
            ),
          NavigationDestination(
            key: const Key('nav-chats'),
            icon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              child: const Icon(Icons.forum_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              child: const Icon(Icons.forum),
            ),
            label: l10n.navChats,
          ),
          NavigationDestination(
            key: const Key('nav-groups'),
            icon: const Icon(Icons.groups_outlined),
            selectedIcon: const Icon(Icons.groups),
            label: l10n.navGroups,
          ),
          NavigationDestination(
            key: const Key('nav-profile'),
            icon: const Icon(Icons.card_giftcard_outlined),
            selectedIcon: const Icon(Icons.card_giftcard),
            label: l10n.navProfile,
          ),
        ],
      ),
    );
  }
}
