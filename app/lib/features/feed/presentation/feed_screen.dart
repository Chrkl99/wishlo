import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/widgets/empty_state.dart';
import '../../profile/presentation/widgets/profile_switcher.dart';

/// Platzhalter für den vertikalen Video-Feed (Meilenstein 3).
/// Oben links: Profilwechsel (für wen gelikt wird).
class FeedScreen extends StatelessWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          leading: const ProfileSwitcherButton(),
          title: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.center,
            dividerColor: Colors.transparent,
            tabs: [
              Tab(text: l10n.feedTabForYou),
              Tab(text: l10n.feedTabFriends),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            EmptyState(icon: Icons.auto_awesome, message: l10n.feedEmpty),
            EmptyState(icon: Icons.people_outline, message: l10n.feedEmpty),
          ],
        ),
      ),
    );
  }
}
