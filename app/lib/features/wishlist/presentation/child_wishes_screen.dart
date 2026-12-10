import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/app_failure_message.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/theme/wishlo_theme.dart';
import '../../../core/widgets/empty_state.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../profile/presentation/widgets/labels.dart';
import 'widgets/wishlist_pane.dart';
import 'wishlist_controller.dart';

/// Wunschlisten eines Kindes für die Eltern: mehrere Listen, Budget,
/// sortieren, Notizen, teilen. Eltern sehen Reservierungen mit Namen.
class ChildWishesScreen extends ConsumerWidget {
  const ChildWishesScreen({required this.profileId, super.key});

  final String profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final overview = ref.watch(profileOverviewProvider(profileId));
    return Scaffold(
      appBar: AppBar(
        title: Text(
          overview.value == null
              ? ''
              : l10n.childWishesTitle(overview.value!.name),
        ),
      ),
      body: overview.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off,
          message: AppFailure.from(e).message(l10n),
        ),
        data: (child) => NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: ProfileHeader(
                  name: child.name,
                  avatarUrl: child.avatarUrl,
                  avatarPreset: child.avatarPreset,
                  birthday: child.birthday,
                  subtitle: child.ageGroup == null
                      ? null
                      : ageGroupLabel(l10n, child.ageGroup!),
                  ringColor: WishloTheme.of(context).kidModeFrame,
                ),
              ),
            ),
          ],
          body: WishlistPane(
            profileId: child.id,
            ownerName: child.name,
            isManager: child.isManager,
            isChild: true,
            birthday: child.birthday,
          ),
        ),
      ),
    );
  }
}
