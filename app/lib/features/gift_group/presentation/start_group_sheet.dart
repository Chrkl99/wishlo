import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure_message.dart';
import '../../../core/format/money.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/widgets/snack.dart';
import '../domain/gift_group.dart';
import 'gift_group_controller.dart';
import 'widgets/group_widgets.dart';

/// Gruppe für einen Wunsch starten: Preis, Puffer, Frist. Den Zielbetrag
/// (inkl. Auszahlungskosten) rechnet das Backend, hier nur als Vorschau.
class StartGroupSheet extends ConsumerStatefulWidget {
  const StartGroupSheet({
    required this.itemId,
    required this.giftTitle,
    required this.recipientName,
    this.priceCents,
    this.shareToken,
    this.birthDay,
    this.birthMonth,
    super.key,
  });

  final String itemId;
  final String giftTitle;
  final String recipientName;
  final int? priceCents;
  final String? shareToken;
  final int? birthDay;
  final int? birthMonth;

  static Future<void> show(
    BuildContext context, {
    required String itemId,
    required String giftTitle,
    required String recipientName,
    int? priceCents,
    String? shareToken,
    int? birthDay,
    int? birthMonth,
  }) => showGroupSheet<void>(
    context,
    StartGroupSheet(
      itemId: itemId,
      giftTitle: giftTitle,
      recipientName: recipientName,
      priceCents: priceCents,
      shareToken: shareToken,
      birthDay: birthDay,
      birthMonth: birthMonth,
    ),
  );

  @override
  ConsumerState<StartGroupSheet> createState() => _StartGroupSheetState();
}

class _StartGroupSheetState extends ConsumerState<StartGroupSheet> {
  late final _gift = TextEditingController(
    text: widget.priceCents == null ? '' : _plain(widget.priceCents!),
  );
  final _buffer = TextEditingController();
  late DateTime _deadline = suggestDeadline(
    DateTime.now(),
    birthDay: widget.birthDay,
    birthMonth: widget.birthMonth,
  );
  int? _giftCents;
  int _bufferCents = 0;
  bool _bufferValid = true;
  Timer? _debounce;
  var _busy = false;

  static String _plain(int cents) =>
      '${cents ~/ 100},${(cents % 100).toString().padLeft(2, '0')}';

  @override
  void initState() {
    super.initState();
    _giftCents = parseEuroToCents(_gift.text);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _gift.dispose();
    _buffer.dispose();
    super.dispose();
  }

  void _changed() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      final b = _buffer.text.trim();
      final buffer = b.isEmpty ? 0 : parseEuroToCents(b);
      setState(() {
        _giftCents = parseEuroToCents(_gift.text);
        _bufferValid = buffer != null;
        _bufferCents = buffer ?? 0;
      });
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline,
      firstDate: now.add(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(
        () => _deadline = DateTime(picked.year, picked.month, picked.day, 12),
      );
    }
  }

  Future<void> _start() async {
    final l10n = AppLocalizations.of(context);
    final gift = parseEuroToCents(_gift.text);
    final b = _buffer.text.trim();
    final buffer = b.isEmpty ? 0 : parseEuroToCents(b);
    if (gift == null || gift <= 0 || buffer == null) {
      showSnack(context, l10n.startGroupAmountInvalid);
      return;
    }
    setState(() => _busy = true);
    try {
      final id = await ref
          .read(giftGroupActionsProvider.notifier)
          .start(
            StartGroupInput(
              itemId: widget.itemId,
              shareToken: widget.shareToken,
              giftCents: gift,
              bufferCents: buffer,
              deadline: _deadline,
            ),
          );
      if (!mounted) return;
      final router = GoRouter.of(context);
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.startGroupCreated)));
      unawaited(router.push(AppRoutes.group(id)));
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
    final gift = _giftCents;
    final quote = gift == null || gift <= 0 || !_bufferValid
        ? null
        : ref.watch(groupQuoteProvider(gift, _bufferCents));

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.startGroupTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(l10n.startGroupIntro(widget.giftTitle)),
          const SizedBox(height: 16),
          TextField(
            key: const Key('start-group-gift'),
            controller: _gift,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => _changed(),
            decoration: InputDecoration(
              labelText: l10n.startGroupGiftLabel,
              suffixText: '€',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('start-group-buffer'),
            controller: _buffer,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => _changed(),
            decoration: InputDecoration(
              labelText: l10n.startGroupBufferLabel,
              helperText: l10n.startGroupBufferHint,
              helperMaxLines: 2,
              suffixText: '€',
              errorText: _bufferValid ? null : l10n.startGroupAmountInvalid,
            ),
          ),
          const SizedBox(height: 8),
          ListTile(
            key: const Key('start-group-deadline'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_outlined),
            title: Text(l10n.startGroupDeadline),
            subtitle: Text(formatGroupDate(context, _deadline)),
            trailing: const Icon(Icons.edit_calendar_outlined),
            onTap: _pickDate,
          ),
          const SizedBox(height: 8),
          if (quote != null)
            quote.when(
              data: (q) => _QuoteCard(quote: q),
              loading: () => const SizedBox(
                height: 48,
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, _) => Text(
                l10n.startGroupAmountInvalid,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('start-group-create'),
            onPressed: _busy ? null : _start,
            icon: const Icon(Icons.groups),
            label: Text(l10n.startGroupCreate),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.groupInviteHint(widget.recipientName),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _QuoteCard extends StatelessWidget {
  const _QuoteCard({required this.quote});

  final GroupQuote quote;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String eur(int c) => formatCentsIn(context, c);
    return Card(
      key: const Key('start-group-quote'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BreakdownRow(l10n.groupBreakdownGift, eur(quote.giftCents)),
            if (quote.bufferCents > 0)
              BreakdownRow(l10n.groupBreakdownBuffer, eur(quote.bufferCents)),
            BreakdownRow(
              l10n.groupBreakdownPayoutFee,
              eur(quote.payoutFeeCents),
            ),
            const Divider(),
            BreakdownRow(
              l10n.groupBreakdownTarget,
              eur(quote.targetCents),
              strong: true,
            ),
            const SizedBox(height: 6),
            Text(
              l10n.startGroupPerPerson(
                eur(quote.targetCents),
                eur(quote.perMemberCents),
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// Zeile "Bezeichnung ...... Betrag".
class BreakdownRow extends StatelessWidget {
  const BreakdownRow(this.label, this.value, {this.strong = false, super.key});

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final style = strong
        ? Theme.of(context).textTheme.titleSmall
        : Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}
