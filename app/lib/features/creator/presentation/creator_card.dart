import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../domain/creator_status.dart';
import 'creator_controller.dart';

/// Kasten im eigenen Profil: bewerben bzw. Stand der Bewerbung.
class CreatorCard extends ConsumerWidget {
  const CreatorCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(creatorStatusControllerProvider).value;
    if (status == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    String date(DateTime d) => DateFormat.yMd(locale).format(d);

    final percent = status.commissionBp == null
        ? null
        : NumberFormat.decimalPattern(locale)
              .format(status.commissionBp! / 100);

    // Angenommen / Wishlo-Team: Status als Zeile, Einnahmen als eigene Zeile
    if (status.isAdmin || status.state == CreatorApplicationState.accepted) {
      return Column(
        key: const Key('creator-card'),
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(
              Icons.verified_outlined,
              color: theme.colorScheme.onSurface,
            ),
            title: Text(
              status.isAdmin ? l10n.creatorAdminBadge : l10n.creatorCardTitle,
              key: Key(status.isAdmin ? 'creator-admin' : 'creator-accepted'),
            ),
            subtitle: status.isAdmin || percent == null
                ? null
                : Text(l10n.creatorCommission(percent)),
          ),
          // Creator: Einnahmen (das Wishlo-Team sieht sie im Web-Admin)
          if (!status.isAdmin)
            ListTile(
              key: const Key('creator-earnings'),
              leading: const Icon(Icons.payments_outlined),
              title: Text(l10n.creatorEarningsButton),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push(AppRoutes.creatorEarnings),
            ),
        ],
      );
    }
    if (status.state == CreatorApplicationState.none) {
      return Padding(
        key: const Key('creator-card'),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: OutlinedButton.icon(
          key: const Key('creator-apply'),
          onPressed: () => context.push(AppRoutes.creatorApply),
          icon: const Icon(Icons.videocam_outlined),
          label: Text(l10n.creatorApplyButton),
        ),
      );
    }

    final List<Widget> body;
    IconData icon = Icons.videocam_outlined;
    switch (status.state) {
      case CreatorApplicationState.pending:
        icon = Icons.hourglass_top;
        body = [
          Text(l10n.creatorStatusPending, key: const Key('creator-pending')),
          if (status.appliedAt != null)
            Text(
              l10n.creatorAppliedOn(date(status.appliedAt!)),
              style: theme.textTheme.bodySmall,
            ),
        ];
      case CreatorApplicationState.rejected:
      case CreatorApplicationState.none:
      case CreatorApplicationState.accepted:
        icon = Icons.info_outline;
        body = [
          Text(l10n.creatorStatusRejected, key: const Key('creator-rejected')),
          if (status.rejectReason != null)
            Text(
              l10n.creatorRejectReason(status.rejectReason!),
              key: const Key('creator-reject-reason'),
              style: theme.textTheme.bodyMedium?.copyWith(
                fontStyle: FontStyle.italic,
              ),
            ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              key: const Key('creator-apply-again'),
              onPressed: () => context.push(AppRoutes.creatorApply),
              child: Text(l10n.creatorApplyAgain),
            ),
          ),
        ];
    }

    return Card(
      key: const Key('creator-card'),
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.creatorCardTitle,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  ...body,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
