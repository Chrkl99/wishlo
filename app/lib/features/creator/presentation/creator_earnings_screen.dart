import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/app_failure_message.dart';
import '../../../core/format/money.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../payments/data/payments_repository.dart';
import '../../prices/data/prices_repository.dart';
import '../../upload/domain/shop_link.dart';
import '../domain/creator_earnings.dart';
import 'creator_controller.dart';

/// Creator-Dashboard: Klicks, Käufe, offene und bestätigte Provision je Video
/// und gesamt, Auszahlungsregeln, Auszahlungskonto (Stripe Connect Express)
/// und der Hinweis, dass Amazon-Käufe keinem Video zugeordnet werden können.
class CreatorEarningsScreen extends ConsumerWidget {
  const CreatorEarningsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final earnings = ref.watch(creatorEarningsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.earningsTitle)),
      body: earnings.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(AppFailure.from(e).message(l10n)),
                const SizedBox(height: 8),
                TextButton(
                  key: const Key('earnings-retry'),
                  onPressed: () => ref.invalidate(creatorEarningsProvider),
                  child: Text(l10n.actionRetry),
                ),
              ],
            ),
          ),
        ),
        data: (e) => RefreshIndicator(
          onRefresh: () => ref.refresh(creatorEarningsProvider.future),
          child: _EarningsView(earnings: e),
        ),
      ),
    );
  }
}

class _EarningsView extends ConsumerWidget {
  const _EarningsView({required this.earnings});

  final CreatorEarnings earnings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final t = earnings.totals;
    String money(int cents) => formatCentsIn(context, cents);
    final percent = NumberFormat.decimalPattern(locale)
        .format(earnings.commissionBp / 100);
    final count = NumberFormat.decimalPattern(locale);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(l10n.earningsShare(percent), key: const Key('earnings-share')),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _Tile(
              key: const Key('earnings-clicks'),
              label: l10n.earningsClicks,
              value: count.format(t.clicks),
            ),
            _Tile(
              key: const Key('earnings-purchases'),
              label: l10n.earningsPurchases,
              value: count.format(t.purchases),
            ),
            _Tile(
              key: const Key('earnings-open'),
              label: l10n.earningsOpen,
              value: money(t.openCents),
              hint: l10n.earningsOpenHint,
            ),
            _Tile(
              key: const Key('earnings-confirmed'),
              label: l10n.earningsConfirmed,
              value: money(t.confirmedCents),
            ),
            _Tile(
              key: const Key('earnings-payable'),
              label: l10n.earningsPayable,
              value: money(t.payableCents),
              highlight: true,
            ),
            _Tile(
              key: const Key('earnings-paid'),
              label: l10n.earningsPaid,
              value: money(t.paidCents),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          l10n.earningsRules(
            earnings.returnDays,
            money(earnings.minPayoutCents),
          ),
          key: const Key('earnings-rules'),
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        _PayoutAccount(earnings: earnings),
        const SizedBox(height: 16),
        _Note(
          key: const Key('earnings-amazon-note'),
          icon: Icons.info_outline,
          text: l10n.earningsAmazonNote,
        ),
        const SizedBox(height: 8),
        _Note(
          key: const Key('earnings-sponsored-note'),
          icon: Icons.campaign_outlined,
          text: l10n.earningsSponsoredNote,
        ),
        const SizedBox(height: 16),
        Text(l10n.earningsVideos, style: theme.textTheme.titleMedium),
        if (earnings.videos.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(l10n.earningsNoVideos),
          ),
        for (final v in earnings.videos)
          ListTile(
            key: Key('earnings-video-${v.videoId}'),
            contentPadding: EdgeInsets.zero,
            title: Text(v.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(
              [
                l10n.earningsVideoStats(v.clicks, v.purchases),
                if (v.kind == VideoKind.wishlo)
                  l10n.earningsVideoMoney(
                    money(v.openCents),
                    money(v.confirmedCents),
                  ),
              ].join('\n'),
            ),
            isThreeLine: v.kind == VideoKind.wishlo,
            trailing: v.kind == VideoKind.sponsored
                ? Chip(
                    label: Text(l10n.earningsSponsoredTag),
                    visualDensity: VisualDensity.compact,
                  )
                : null,
          ),
        if (earnings.payouts.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(l10n.earningsPayouts, style: theme.textTheme.titleMedium),
          for (final p in earnings.payouts)
            ListTile(
              key: Key('earnings-payout-${p.month.year}-${p.month.month}'),
              contentPadding: EdgeInsets.zero,
              title: Text(DateFormat.yMMMM(locale).format(p.month)),
              subtitle: Text(switch (p.status) {
                'paid' => l10n.earningsPayoutPaid,
                'failed' => l10n.earningsPayoutFailed,
                _ => l10n.earningsPayoutPending,
              }),
              trailing: Text(
                money(p.amountCents),
                style: theme.textTheme.titleMedium,
              ),
            ),
        ],
      ],
    );
  }
}

/// Auszahlungskonto bei Stripe (dasselbe wie für Geschenkgruppen).
class _PayoutAccount extends ConsumerStatefulWidget {
  const _PayoutAccount({required this.earnings});

  final CreatorEarnings earnings;

  @override
  ConsumerState<_PayoutAccount> createState() => _PayoutAccountState();
}

class _PayoutAccountState extends ConsumerState<_PayoutAccount> {
  bool _busy = false;

  Future<void> _setup() async {
    setState(() => _busy = true);
    try {
      final result = await ref
          .read(paymentsRepositoryProvider)
          .connectPayoutAccount();
      if (result.url case final url?) {
        await ref.read(linkOpenerProvider)(url);
      }
      ref.invalidate(creatorEarningsProvider);
    } catch (e) {
      if (mounted) showFailure(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final status = widget.earnings.payoutAccount;
    final ready = widget.earnings.payoutReady;
    return Card(
      key: const Key('earnings-account'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  ready ? Icons.check_circle : Icons.account_balance_outlined,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  l10n.earningsAccountTitle,
                  style: theme.textTheme.titleSmall,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(switch (status) {
              'verified' => l10n.earningsAccountVerified,
              'pending' => l10n.earningsAccountPending,
              'restricted' => l10n.earningsAccountRestricted,
              _ => l10n.earningsAccountMissing,
            }, key: const Key('earnings-account-status')),
            if (!ready) ...[
              const SizedBox(height: 8),
              FilledButton.tonal(
                key: const Key('earnings-account-setup'),
                onPressed: _busy ? null : _setup,
                child: Text(
                  status == null
                      ? l10n.earningsAccountSetup
                      : l10n.earningsAccountContinue,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.value,
    this.hint,
    this.highlight = false,
    super.key,
  });

  final String label;
  final String value;
  final String? hint;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final width = (MediaQuery.sizeOf(context).width - 32 - 8) / 2;
    return Container(
      width: width,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: highlight
            ? theme.colorScheme.primaryContainer
            : theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelMedium),
          Text(value, style: theme.textTheme.titleLarge),
          if (hint != null) Text(hint!, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text, super.key});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.onSecondaryContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSecondaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
