import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure_message.dart';
import '../../../core/format/money.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../payments/domain/checkout.dart';
import '../domain/gift_group.dart';
import 'gift_group_controller.dart';
import 'start_group_sheet.dart';
import 'widgets/group_widgets.dart';

/// Zahlungsart wählen; Anteil und Servicegebühr stehen getrennt da.
/// Bezahlt wird auf der Seite von Stripe (Apple Pay/Google Pay über "Karte").
class PaySheet extends ConsumerStatefulWidget {
  const PaySheet({required this.group, super.key});

  final GiftGroup group;

  static Future<void> show(BuildContext context, GiftGroup group) =>
      showGroupSheet<void>(context, PaySheet(group: group));

  @override
  ConsumerState<PaySheet> createState() => _PaySheetState();
}

class _PaySheetState extends ConsumerState<PaySheet> {
  late PayMethod? _method = widget.group.methods.firstOrNull?.method;
  var _busy = false;

  String _label(AppLocalizations l10n, PayMethod m) => switch (m) {
    PayMethod.card => l10n.payMethodCard,
    PayMethod.sepaDebit => l10n.payMethodSepa,
  };

  Future<void> _pay() async {
    final method = _method;
    if (method == null) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await ref
          .read(giftGroupActionsProvider.notifier)
          .pay(widget.group.id, method);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.payOpened)));
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        showFailure(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final g = widget.group;
    final share = g.myShareCents ?? 0;
    String eur(int c) => formatCentsIn(context, c, currency: g.currency);
    final selected = g.methods.where((m) => m.method == _method).firstOrNull;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.payTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(groupTitle(l10n, g), style: theme.textTheme.bodyMedium),
          const SizedBox(height: 12),
          RadioGroup<PayMethod>(
            groupValue: _method,
            onChanged: (m) => setState(() => _method = m),
            child: Column(
              children: [
                for (final m in g.methods)
                  RadioListTile<PayMethod>(
                    key: Key('pay-method-${m.method.dbValue}'),
                    contentPadding: EdgeInsets.zero,
                    value: m.method,
                    title: Text(_label(l10n, m.method)),
                    subtitle: Text(
                      [
                        '${l10n.payFee} ${eur(m.feeCents ?? 0)}',
                        if (m.method == PayMethod.sepaDebit)
                          l10n.payMethodSepaHint,
                      ].join(' · '),
                    ),
                  ),
              ],
            ),
          ),
          if (selected != null)
            Card(
              key: const Key('pay-breakdown'),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    BreakdownRow(l10n.payShare, eur(share)),
                    BreakdownRow(l10n.payFee, eur(selected.feeCents ?? 0)),
                    const Divider(),
                    BreakdownRow(
                      l10n.payTotal,
                      eur(totalWithFee(share, selected)),
                      strong: true,
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          Text(l10n.payFeeHint, style: theme.textTheme.bodySmall),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('pay-continue'),
            onPressed: _busy || selected == null ? null : _pay,
            icon: const Icon(Icons.lock_outline),
            label: Text(l10n.payContinue),
          ),
        ],
      ),
    );
  }
}
