import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/app_failure_message.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state.dart';
import '../../profile/domain/profile.dart';
import '../../profile/presentation/my_profiles_controller.dart';
import '../../profile/presentation/widgets/profile_switcher.dart';
import '../domain/feed_item.dart';
import 'feed_controller.dart';
import 'widgets/feed_page_view.dart';

/// Vertikaler Video-Feed mit den Tabs "Für dich" und "Freunde".
/// Oben links: Profilwechsel (für wen gelikt wird).
class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});

  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  FeedTab _tab = FeedTab.forYou;

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(activeProfileProvider);
    // Nur abspielen, wenn dieser Bereich der App sichtbar ist
    final visible = TickerMode.valuesOf(context).enabled;

    return Theme(
      data: AppTheme.dark(),
      child: Builder(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            children: [
              if (profile == null)
                const Center(child: CircularProgressIndicator())
              else
                IndexedStack(
                  index: _tab.index,
                  children: [
                    for (final tab in FeedTab.values)
                      _FeedTabBody(
                        key: ValueKey('${profile.id}-${tab.name}'),
                        profile: profile,
                        tab: tab,
                        active: visible && tab == _tab,
                      ),
                  ],
                ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: [
                      const ProfileSwitcherButton(),
                      const Spacer(),
                      _TabSwitch(
                        tab: _tab,
                        onChanged: (t) => setState(() => _tab = t),
                      ),
                      const Spacer(),
                      const _MuteButton(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeedTabBody extends ConsumerWidget {
  const _FeedTabBody({
    required this.profile,
    required this.tab,
    required this.active,
    super.key,
  });

  final Profile profile;
  final FeedTab tab;
  final bool active;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final feed = ref.watch(feedControllerProvider(profile.id, tab));
    return switch (feed) {
      AsyncData(:final value) when value.items.isEmpty => EmptyState(
        icon: tab == FeedTab.friends
            ? Icons.people_outline
            : Icons.auto_awesome,
        message: tab == FeedTab.friends
            ? l10n.feedEmptyFriends
            : l10n.feedEmptyForYou,
        action: tab == FeedTab.friends && !profile.isChild
            ? FilledButton.tonal(
                onPressed: () => context.push(AppRoutes.friends),
                child: Text(l10n.feedFindFriends),
              )
            : null,
      ),
      AsyncData(:final value) => FeedPageView(
        profile: profile,
        tab: tab,
        state: value,
        active: active,
      ),
      AsyncError(:final error) => EmptyState(
        icon: Icons.wifi_off,
        message:
            '${l10n.feedLoadError}\n${AppFailure.from(error).message(l10n)}',
        action: FilledButton.tonal(
          onPressed: () =>
              ref.invalidate(feedControllerProvider(profile.id, tab)),
          child: Text(l10n.actionRetry),
        ),
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}

/// Eigener Umschalter (Pille) statt Text-Tabs.
class _TabSwitch extends StatelessWidget {
  const _TabSwitch({required this.tab, required this.onChanged});

  final FeedTab tab;
  final ValueChanged<FeedTab> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SegmentedButton<FeedTab>(
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        visualDensity: VisualDensity.compact,
        backgroundColor: Colors.black38,
        foregroundColor: Colors.white,
        selectedBackgroundColor: Colors.white,
        selectedForegroundColor: Colors.black,
        side: const BorderSide(color: Colors.white24),
      ),
      segments: [
        ButtonSegment(
          value: FeedTab.forYou,
          label: Text(l10n.feedTabForYou, key: const Key('tab-for-you')),
        ),
        ButtonSegment(
          value: FeedTab.friends,
          label: Text(l10n.feedTabFriends, key: const Key('tab-friends')),
        ),
      ],
      selected: {tab},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}

class _MuteButton extends ConsumerWidget {
  const _MuteButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final muted = ref.watch(feedMutedProvider);
    return IconButton(
      key: const Key('feed-mute'),
      tooltip: muted ? l10n.feedUnmute : l10n.feedMute,
      color: Colors.white,
      onPressed: () => ref.read(feedMutedProvider.notifier).toggle(),
      icon: Icon(muted ? Icons.volume_off : Icons.volume_up),
    );
  }
}
