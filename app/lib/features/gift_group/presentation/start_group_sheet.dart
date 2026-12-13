import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure_message.dart';
import '../../../core/format/money.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../../../core/widgets/snack.dart';
import '../../profile/presentation/friends_controller.dart';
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
    this.recipientProfileId,
    super.key,
  });

  final String itemId;
  final String giftTitle;
  final String recipientName;
  final int? priceCents;
  final String? shareToken;
  final int? birthDay;
  final int? birthMonth;

  /// Der Beschenkte: taucht nie in der Auswahl der Mitschenkenden auf.
  final String? recipientProfileId;

  static Future<void> show(
    BuildContext context, {
    required String itemId,
    required String giftTitle,
    required String recipientName,
    int? priceCents,
    String? shareToken,
    int? birthDay,
    int? birthMonth,
    String? recipientProfileId,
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
      recipientProfileId: recipientProfileId,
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
  final _members = <String>{};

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
              recipientProfileId: widget.recipientProfileId,
              memberProfileIds: _members.toList(),
            ),
          );
      if (!mounted) return;
      final router = GoRouter.of(context);
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              _members.isEmpty
                  ? l10n.startGroupCreated
                  : l10n.startGroupCreatedWith(_members.length),
            ),
          ),
        );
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
        : ref.watch(
            groupQuoteProvider(
              gift,
              _bufferCents,
              members: _members.length + 1,
            ),
          );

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
          _MemberPicker(
            recipientProfileId: widget.recipientProfileId,
            recipientName: widget.recipientName,
            selected: _members,
            onChanged: () => setState(() {}),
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

/// Wer schenkt mit? Freunde direkt beim Start auswählen (ohne den
/// Beschenkten). Weitere lassen sich später noch einladen.
class _MemberPicker extends ConsumerWidget {
  const _MemberPicker({
    required this.recipientProfileId,
    required this.recipientName,
    required this.selected,
    required this.onChanged,
  });

  final String? recipientProfileId;
  final String recipientName;
  final Set<String> selected;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final friends = (ref.watch(friendsControllerProvider).value?.friends ?? [])
        .where(
          (f) => recipientProfileId != null
              ? f.profileId != recipientProfileId
              : f.name != recipientName,
        )
        .toList();
    if (friends.isEmpty) return const SizedBox.shrink();
    return Column(
      key: const Key('start-group-members'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.startGroupMembersTitle, style: theme.textTheme.titleSmall),
        const SizedBox(height: 2),
        Text(l10n.startGroupMembersHint, style: theme.textTheme.bodySmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final f in friends)
              FilterChip(
                key: Key('start-group-member-${f.profileId}'),
                avatar: ProfileAvatar(
                  name: f.name,
                  avatarUrl: f.avatarUrl,
                  avatarPreset: f.avatarPreset,
                  radius: 12,
                ),
                label: Text(f.name),
                selected: selected.contains(f.profileId),
                onSelected: (on) {
                  on ? selected.add(f.profileId) : selected.remove(f.profileId);
                  onChanged();
                },
              ),
          ],
        ),
      ],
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
              quote.members > 1
                  ? l10n.startGroupPerPersonN(
                      eur(quote.targetCents),
                      eur(quote.perMemberCents),
                      quote.members,
                    )
                  : l10n.startGroupPerPerson(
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
