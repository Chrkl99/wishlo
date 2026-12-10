import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/config/env.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/errors/app_failure_message.dart';
import '../../../core/format/money.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../../../core/widgets/snack.dart';
import '../../chat/presentation/chat_controller.dart';
import '../../prices/data/prices_repository.dart';
import '../../profile/presentation/friends_controller.dart';
import '../data/gift_group_repository.dart';
import '../domain/gift_group.dart';
import 'gift_group_controller.dart';
import 'pay_sheet.dart';
import 'start_group_sheet.dart';
import 'widgets/group_widgets.dart';

/// Link zum Beitreten (App und Web nutzen denselben Pfad).
Uri groupInviteLink(String base, String token) => Uri.parse('$base/g/$token');

/// Eine Geschenkgruppe: Fortschritt (live), mein Anteil, Mitglieder,
/// Einladen und – für den Organisator – Verwaltung und Auszahlung.
class GroupScreen extends ConsumerWidget {
  const GroupScreen({required this.groupId, super.key});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final group = ref.watch(giftGroupProvider(groupId));
    final g = group.value;

    return Scaffold(
      appBar: AppBar(
        title: Text(g == null ? l10n.groupsTitle : groupTitle(l10n, g)),
        actions: [
          if (g != null && g.isMember) _GroupChatButton(groupId: g.id),
          if (g != null) _GroupMenu(group: g),
        ],
      ),
      body: switch (group) {
        AsyncValue(value: final g?) => RefreshIndicator(
          onRefresh: () => ref.refresh(giftGroupProvider(groupId).future),
          child: _GroupBody(group: g),
        ),
        AsyncValue(:final error?) => EmptyState(
          icon: Icons.cloud_off,
          message: AppFailure.from(error).message(l10n),
          action: FilledButton(
            onPressed: () => ref.invalidate(giftGroupProvider(groupId)),
            child: Text(l10n.actionRetry),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

/// Öffnet den Chat der Gruppe (der Beschenkte ist dort nie Mitglied).
class _GroupChatButton extends ConsumerWidget {
  const _GroupChatButton({required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return IconButton(
      key: const Key('group-chat'),
      tooltip: l10n.groupChat,
      icon: const Icon(Icons.forum_outlined),
      onPressed: () async {
        final router = GoRouter.of(context);
        try {
          final id = await ref
              .read(chatActionsProvider.notifier)
              .giftGroupChat(groupId);
          if (id == null) throw const AppFailure.notFound();
          await router.push(AppRoutes.chat(id));
        } catch (e) {
          if (context.mounted) showFailure(context, e);
        }
      },
    );
  }
}

/// Führt eine Aktion aus und zeigt danach eine Meldung oder den Fehler.
Future<void> _run(
  BuildContext context,
  Future<String?> Function() action,
) async {
  try {
    final done = await action();
    if (context.mounted && done != null) showSnack(context, done);
  } catch (e) {
    if (context.mounted) showFailure(context, e);
  }
}

enum _MenuAction { edit, split, cancel, leave }

class _GroupMenu extends ConsumerWidget {
  const _GroupMenu({required this.group});

  final GiftGroup group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final g = group;
    final open = g.status == GroupStatus.open;
    final items = <PopupMenuEntry<_MenuAction>>[
      if (g.isOrganizer && open) ...[
        PopupMenuItem(value: _MenuAction.edit, child: Text(l10n.groupEdit)),
        PopupMenuItem(value: _MenuAction.split, child: Text(l10n.groupSplit)),
      ],
      if (g.isOrganizer && g.status.isActive && g.payoutStatus == null)
        PopupMenuItem(
          key: const Key('group-menu-cancel'),
          value: _MenuAction.cancel,
          child: Text(l10n.groupCancel),
        ),
      if (g.isMember && !g.isOrganizer && open && !g.myPaid && !g.myProcessing)
        PopupMenuItem(
          key: const Key('group-menu-leave'),
          value: _MenuAction.leave,
          child: Text(l10n.groupLeave),
        ),
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    final actions = ref.read(giftGroupActionsProvider.notifier);
    return PopupMenuButton<_MenuAction>(
      key: const Key('group-menu'),
      itemBuilder: (_) => items,
      onSelected: (a) async {
        switch (a) {
          case _MenuAction.edit:
            await showGroupSheet<void>(context, _EditGroupSheet(group: g));
          case _MenuAction.split:
            await showGroupSheet<void>(context, _SplitSheet(group: g));
          case _MenuAction.cancel:
            if (await confirmGroupAction(
                  context,
                  message: l10n.groupCancelConfirm,
                  confirm: l10n.groupCancel,
                ) &&
                context.mounted) {
              await _run(context, () async {
                await actions.cancel(g.id);
                return l10n.groupCancelled;
              });
            }
          case _MenuAction.leave:
            if (await confirmGroupAction(
                  context,
                  message: l10n.groupLeaveConfirm,
                  confirm: l10n.groupLeave,
                ) &&
                context.mounted) {
              final router = GoRouter.of(context);
              await _run(context, () async {
                await actions.leave(g.id);
                router.go(AppRoutes.groups);
                return l10n.groupLeft;
              });
            }
        }
      },
    );
  }
}

class _GroupBody extends ConsumerWidget {
  const _GroupBody({required this.group});

  final GiftGroup group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final g = group;
    String eur(int c) => formatCentsIn(context, c, currency: g.currency);

    final banner = switch (g.status) {
      GroupStatus.funded => l10n.groupFundedHint(g.organizerName ?? ''),
      GroupStatus.paidOut => l10n.groupClosedPaidOut(g.organizerName ?? ''),
      GroupStatus.completed => l10n.groupClosedCompleted,
      GroupStatus.refunded => l10n.groupClosedRefunded,
      GroupStatus.cancelled => l10n.groupClosedCancelled,
      GroupStatus.open => null,
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Row(
          children: [
            GroupImage(url: g.product?.imageUrl, size: 64),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(groupTitle(l10n, g), style: theme.textTheme.titleLarge),
                  const SizedBox(height: 2),
                  Text(l10n.groupFor(g.recipient.name)),
                  if (g.deadline != null && g.status == GroupStatus.open)
                    Text(
                      l10n.groupDeadlineOn(
                        formatGroupDate(context, g.deadline!),
                      ),
                      style: theme.textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            GroupStatusChip(status: g.status),
          ],
        ),
        const SizedBox(height: 16),
        GroupProgress(
          collectedCents: g.collectedCents,
          targetCents: g.targetCents,
          currency: g.currency,
          deadline: g.deadline,
          status: g.status,
        ),
        const SizedBox(height: 4),
        Text(
          l10n.groupPaidCount(g.paidCount, g.members.length),
          key: const Key('group-paid-count'),
          style: theme.textTheme.bodySmall,
        ),
        if (banner != null) ...[
          const SizedBox(height: 12),
          Card(
            key: const Key('group-banner'),
            color: theme.colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(banner),
            ),
          ),
        ],
        if (g.isMember) ...[const SizedBox(height: 12), _MyShareCard(group: g)],
        const SizedBox(height: 4),
        ExpansionTile(
          key: const Key('group-breakdown'),
          tilePadding: EdgeInsets.zero,
          title: Text(l10n.groupBreakdownTitle),
          childrenPadding: const EdgeInsets.only(bottom: 8),
          children: [
            if (g.giftCents != null)
              BreakdownRow(l10n.groupBreakdownGift, eur(g.giftCents!)),
            if (g.bufferCents > 0)
              BreakdownRow(l10n.groupBreakdownBuffer, eur(g.bufferCents)),
            BreakdownRow(l10n.groupBreakdownPayoutFee, eur(g.payoutFeeCents)),
            if (g.targetCents != null)
              BreakdownRow(
                l10n.groupBreakdownTarget,
                eur(g.targetCents!),
                strong: true,
              ),
            const SizedBox(height: 6),
            Text(l10n.groupBreakdownHint, style: theme.textTheme.bodySmall),
          ],
        ),
        if (g.isOrganizer &&
            g.status != GroupStatus.cancelled &&
            g.status != GroupStatus.refunded) ...[
          const SizedBox(height: 8),
          _OrganizerCard(group: g),
        ],
        if (g.hasReceipt && g.receiptPath != null) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('group-receipt-show'),
            onPressed: () => _run(context, () async {
              final url = await ref
                  .read(giftGroupRepositoryProvider)
                  .receiptUrl(g.receiptPath!);
              await ref.read(linkOpenerProvider)(Uri.parse(url));
              return null;
            }),
            icon: const Icon(Icons.receipt_long_outlined),
            label: Text(l10n.groupReceiptShow),
          ),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.groupMembers,
                style: theme.textTheme.titleMedium,
              ),
            ),
            if (g.isMember && g.status == GroupStatus.open)
              TextButton.icon(
                key: const Key('group-add-friends'),
                onPressed: () => showGroupSheet<void>(
                  context,
                  _FriendsPickerSheet(group: g),
                ),
                icon: const Icon(Icons.person_add_alt),
                label: Text(l10n.groupInviteFriends),
              ),
          ],
        ),
        for (final m in g.members) _MemberTile(group: g, member: m),
        if (g.isMember &&
            g.status == GroupStatus.open &&
            g.inviteToken != null) ...[
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            key: const Key('group-invite-link'),
            onPressed: () {
              final link = groupInviteLink(
                MediaEnv.shareBaseUrl,
                g.inviteToken!,
              ).toString();
              SharePlus.instance.share(
                ShareParams(
                  text: l10n.groupInviteText(g.recipient.name, link),
                  subject: groupTitle(l10n, g),
                ),
              );
            },
            icon: const Icon(Icons.ios_share),
            label: Text(l10n.groupInviteLink),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.groupInviteHint(g.recipient.name),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}

class _MyShareCard extends StatelessWidget {
  const _MyShareCard({required this.group});

  final GiftGroup group;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final g = group;
    final share = g.myShareCents;
    String eur(int c) => formatCentsIn(context, c, currency: g.currency);

    final Widget trailing;
    if (g.myPaid) {
      trailing = Chip(
        key: const Key('group-my-paid'),
        avatar: const Icon(Icons.check_circle, size: 18),
        label: Text(l10n.groupPaid),
      );
    } else if (g.myProcessing) {
      trailing = Chip(
        key: const Key('group-my-processing'),
        avatar: const Icon(Icons.hourglass_top, size: 18),
        label: Text(l10n.groupProcessing),
      );
    } else if (g.canPay) {
      trailing = FilledButton(
        key: const Key('group-pay'),
        onPressed: () => PaySheet.show(context, g),
        child: Text(l10n.groupPay),
      );
    } else {
      trailing = const SizedBox.shrink();
    }

    return Card(
      key: const Key('group-my-share'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.groupMyShare,
                        style: theme.textTheme.labelLarge,
                      ),
                      if (share != null)
                        Text(
                          eur(share),
                          key: const Key('group-my-share-amount'),
                          style: theme.textTheme.headlineSmall,
                        )
                      else
                        Text(l10n.groupMyShareOpen),
                    ],
                  ),
                ),
                trailing,
              ],
            ),
            if (g.myRefundedCents > 0) ...[
              const SizedBox(height: 6),
              Text(
                l10n.groupRefundedMine(eur(g.myRefundedCents)),
                key: const Key('group-my-refund'),
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MemberTile extends ConsumerWidget {
  const _MemberTile({required this.group, required this.member});

  final GiftGroup group;
  final GroupMember member;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final m = member;
    final g = group;
    final tags = [
      if (m.isMe) l10n.groupMemberMe,
      if (m.isOrganizer) l10n.groupMemberOrganizer,
      if (m.isGuest) l10n.groupMemberGuest,
    ];
    final canTransfer =
        g.isOrganizer &&
        !m.isMe &&
        !m.isGuest &&
        g.status.isActive &&
        g.payoutStatus == null;
    return ListTile(
      key: Key('group-member-${m.id}'),
      contentPadding: EdgeInsets.zero,
      leading: ProfileAvatar(
        name: m.name,
        avatarUrl: m.avatarUrl,
        avatarPreset: m.avatarPreset,
        radius: 20,
      ),
      title: Text(m.name),
      subtitle: tags.isEmpty ? null : Text(tags.join(' · ')),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (m.shareCents != null)
            Text(formatCentsIn(context, m.shareCents!, currency: g.currency)),
          const SizedBox(width: 8),
          Icon(
            m.paid
                ? Icons.check_circle
                : m.processing
                ? Icons.hourglass_top
                : Icons.radio_button_unchecked,
            size: 20,
            color: m.paid ? Theme.of(context).colorScheme.primary : null,
          ),
          if (canTransfer)
            PopupMenuButton<String>(
              key: Key('group-member-menu-${m.id}'),
              itemBuilder: (_) => [
                PopupMenuItem(
                  key: const Key('group-transfer'),
                  value: 'transfer',
                  child: Text(l10n.groupTransfer),
                ),
              ],
              onSelected: (_) async {
                if (!await confirmGroupAction(
                      context,
                      message: l10n.groupTransferConfirm(m.name),
                      confirm: l10n.groupTransfer,
                    ) ||
                    !context.mounted) {
                  return;
                }
                await _run(context, () async {
                  await ref
                      .read(giftGroupActionsProvider.notifier)
                      .transferOrganizer(g.id, m.id);
                  return l10n.groupTransferDone(m.name);
                });
              },
            ),
        ],
      ),
    );
  }
}

/// Organisator: erinnern, Auszahlungskonto, Auszahlung, Beleg.
class _OrganizerCard extends ConsumerWidget {
  const _OrganizerCard({required this.group});

  final GiftGroup group;

  Future<void> _payout(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    var keepBuffer = false;
    if (group.bufferCents > 0) {
      final choice = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.groupPayoutKeepTitle),
          content: Text(l10n.groupPayoutKeepHint),
          actions: [
            TextButton(
              key: const Key('payout-refund-buffer'),
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.groupPayoutRefundBuffer),
            ),
            FilledButton(
              key: const Key('payout-keep-buffer'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.groupPayoutKeepBuffer),
            ),
          ],
        ),
      );
      if (choice == null) return;
      keepBuffer = choice;
    }
    if (!context.mounted) return;
    await _run(context, () async {
      await ref
          .read(giftGroupActionsProvider.notifier)
          .payout(group.id, keepBuffer: keepBuffer);
      return l10n.groupPayoutDone;
    });
  }

  Future<void> _receipt(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final camera = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const Key('receipt-camera'),
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(l10n.groupReceiptCamera),
              onTap: () => Navigator.pop(context, true),
            ),
            ListTile(
              key: const Key('receipt-gallery'),
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l10n.groupReceiptGallery),
              onTap: () => Navigator.pop(context, false),
            ),
          ],
        ),
      ),
    );
    if (camera == null || !context.mounted) return;
    await _run(context, () async {
      final ok = await ref
          .read(giftGroupActionsProvider.notifier)
          .uploadReceipt(group.id, camera: camera);
      return ok ? l10n.groupReceiptDone : null;
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final g = group;
    final actions = ref.read(giftGroupActionsProvider.notifier);
    final account = g.payoutAccount ?? PayoutAccountStatus.none;
    final open = g.status == GroupStatus.open;
    final canPayout =
        g.status == GroupStatus.funded &&
        account == PayoutAccountStatus.verified &&
        (g.payoutStatus == null || g.payoutStatus == 'failed');

    final accountText = switch (account) {
      PayoutAccountStatus.none => l10n.groupPayoutAccountNone,
      PayoutAccountStatus.pending => l10n.groupPayoutAccountPending,
      PayoutAccountStatus.restricted => l10n.groupPayoutAccountRestricted,
      PayoutAccountStatus.verified => l10n.groupPayoutAccountVerified,
    };

    return Card(
      key: const Key('group-organizer'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.groupOrganizerTools, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (open)
              OutlinedButton.icon(
                key: const Key('group-nudge'),
                onPressed: () => _run(context, () async {
                  final n = await actions.nudge(g.id);
                  return l10n.groupNudged(n);
                }),
                icon: const Icon(Icons.notifications_active_outlined),
                label: Text(l10n.groupNudge),
              ),
            if (g.status.isActive) ...[
              const SizedBox(height: 12),
              Text(l10n.groupPayoutTitle, style: theme.textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(
                accountText,
                key: const Key('group-payout-account'),
                style: theme.textTheme.bodySmall,
              ),
              if (account != PayoutAccountStatus.verified) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const Key('group-connect'),
                  onPressed: () => _run(context, () async {
                    await actions.connectPayoutAccount(g.id);
                    return null;
                  }),
                  icon: const Icon(Icons.account_balance_outlined),
                  label: Text(
                    account == PayoutAccountStatus.none
                        ? l10n.groupConnect
                        : l10n.groupConnectContinue,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              if (g.payoutStatus == 'pending')
                Text(l10n.groupPayoutPending)
              else if (canPayout)
                FilledButton.icon(
                  key: const Key('group-payout'),
                  onPressed: () => _payout(context, ref),
                  icon: const Icon(Icons.payments_outlined),
                  label: Text(l10n.groupPayout),
                )
              else if (open)
                Text(l10n.groupPayoutWaiting, style: theme.textTheme.bodySmall),
            ],
            if (g.status == GroupStatus.paidOut) ...[
              Text(l10n.groupReceiptHint),
              const SizedBox(height: 8),
              FilledButton.icon(
                key: const Key('group-receipt'),
                onPressed: () => _receipt(context, ref),
                icon: const Icon(Icons.receipt_long_outlined),
                label: Text(l10n.groupReceipt),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Ziel (Geschenk + Puffer) und Frist ändern; senken erlaubt das Kaufen mit
/// dem bereits gesammelten Geld.
class _EditGroupSheet extends ConsumerStatefulWidget {
  const _EditGroupSheet({required this.group});

  final GiftGroup group;

  @override
  ConsumerState<_EditGroupSheet> createState() => _EditGroupSheetState();
}

class _EditGroupSheetState extends ConsumerState<_EditGroupSheet> {
  static String _plain(int c) =>
      '${c ~/ 100},${(c % 100).toString().padLeft(2, '0')}';

  late final _gift = TextEditingController(
    text: widget.group.giftCents == null ? '' : _plain(widget.group.giftCents!),
  );
  late final _buffer = TextEditingController(
    text: widget.group.bufferCents == 0 ? '' : _plain(widget.group.bufferCents),
  );
  late DateTime? _deadline = widget.group.deadline?.toLocal();
  var _busy = false;

  @override
  void dispose() {
    _gift.dispose();
    _buffer.dispose();
    super.dispose();
  }

  Future<void> _save() async {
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
      await ref
          .read(giftGroupActionsProvider.notifier)
          .update(
            widget.group.id,
            giftCents: gift,
            bufferCents: buffer,
            deadline: _deadline,
          );
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.pop(context);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.saved)));
      }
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
    final now = DateTime.now();
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.groupEdit, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(l10n.groupEditHint, style: theme.textTheme.bodySmall),
          const SizedBox(height: 12),
          TextField(
            key: const Key('group-edit-gift'),
            controller: _gift,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.startGroupGiftLabel,
              suffixText: '€',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('group-edit-buffer'),
            controller: _buffer,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.startGroupBufferLabel,
              suffixText: '€',
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_outlined),
            title: Text(l10n.startGroupDeadline),
            subtitle: Text(
              _deadline == null ? '–' : formatGroupDate(context, _deadline!),
            ),
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _deadline ?? now.add(const Duration(days: 14)),
                firstDate: now.add(const Duration(days: 1)),
                lastDate: now.add(const Duration(days: 365)),
              );
              if (picked != null) {
                setState(
                  () => _deadline = DateTime(
                    picked.year,
                    picked.month,
                    picked.day,
                    12,
                  ),
                );
              }
            },
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('group-edit-save'),
            onPressed: _busy ? null : _save,
            child: Text(l10n.actionSave),
          ),
        ],
      ),
    );
  }
}

/// Aufteilung: gleichmäßig oder frei; bezahlte Anteile bleiben fest.
class _SplitSheet extends ConsumerStatefulWidget {
  const _SplitSheet({required this.group});

  final GiftGroup group;

  @override
  ConsumerState<_SplitSheet> createState() => _SplitSheetState();
}

class _SplitSheetState extends ConsumerState<_SplitSheet> {
  late SplitMode _mode = widget.group.splitMode;
  late final Map<String, TextEditingController> _fields = {
    for (final m in widget.group.members)
      m.id: TextEditingController(
        text: m.shareCents == null
            ? ''
            : '${m.shareCents! ~/ 100},'
                  '${(m.shareCents! % 100).toString().padLeft(2, '0')}',
      ),
  };
  var _busy = false;

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  int? get _sum {
    var sum = 0;
    for (final c in _fields.values) {
      final v = c.text.trim().isEmpty ? 0 : parseEuroToCents(c.text);
      if (v == null) return null;
      sum += v;
    }
    return sum;
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final g = widget.group;
    Map<String, int>? shares;
    if (_mode == SplitMode.custom) {
      if (_sum != g.targetCents) {
        showSnack(context, l10n.groupSplitMismatch);
        return;
      }
      shares = {
        for (final e in _fields.entries)
          e.key: e.value.text.trim().isEmpty
              ? 0
              : parseEuroToCents(e.value.text)!,
      };
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(giftGroupActionsProvider.notifier)
          .setSplit(g.id, _mode, shares: shares);
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.pop(context);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.saved)));
      }
    } on InvalidInputFailure {
      if (mounted) {
        setState(() => _busy = false);
        showSnack(context, l10n.groupSplitMismatch);
      }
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
    final sum = _sum;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.groupSplit, style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          SegmentedButton<SplitMode>(
            key: const Key('group-split-mode'),
            segments: [
              ButtonSegment(
                value: SplitMode.equal,
                label: Text(l10n.groupSplitEqual),
              ),
              ButtonSegment(
                value: SplitMode.custom,
                label: Text(l10n.groupSplitCustom),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (s) => setState(() => _mode = s.first),
          ),
          if (_mode == SplitMode.custom) ...[
            const SizedBox(height: 12),
            for (final m in g.members)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TextField(
                  key: Key('group-split-${m.id}'),
                  controller: _fields[m.id],
                  enabled: !m.locked,
                  onChanged: (_) => setState(() {}),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: m.name,
                    suffixText: '€',
                    helperText: m.locked ? l10n.groupPaid : null,
                  ),
                ),
              ),
            Text(
              l10n.groupSplitSum(
                sum == null ? '–' : formatCentsIn(context, sum),
                formatCentsIn(context, g.targetCents ?? 0),
              ),
              key: const Key('group-split-sum'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: sum == g.targetCents ? null : theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('group-split-save'),
            onPressed: _busy ? null : _save,
            child: Text(l10n.actionSave),
          ),
        ],
      ),
    );
  }
}

/// Freunde auswählen, die noch nicht dabei sind.
class _FriendsPickerSheet extends ConsumerStatefulWidget {
  const _FriendsPickerSheet({required this.group});

  final GiftGroup group;

  @override
  ConsumerState<_FriendsPickerSheet> createState() =>
      _FriendsPickerSheetState();
}

class _FriendsPickerSheetState extends ConsumerState<_FriendsPickerSheet> {
  final _selected = <String>{};
  var _busy = false;

  Future<void> _add() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final n = await ref
          .read(giftGroupActionsProvider.notifier)
          .addMembers(widget.group.id, _selected.toList());
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.pop(context);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.groupFriendsAdded(n))));
      }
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
    final memberIds = {for (final m in g.members) ?m.profileId};
    final overview = ref.watch(friendsControllerProvider);
    // Der Beschenkte taucht nie als Vorschlag auf
    final friends = (overview.value?.friends ?? const [])
        .where(
          (f) =>
              f.profileId != g.recipient.id && !memberIds.contains(f.profileId),
        )
        .toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              l10n.groupFriendsTitle,
              style: theme.textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: 8),
          if (overview.isLoading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (friends.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.groupFriendsEmpty),
            )
          else
            for (final f in friends)
              CheckboxListTile(
                key: Key('group-friend-${f.profileId}'),
                value: _selected.contains(f.profileId),
                onChanged: (v) => setState(
                  () => v == true
                      ? _selected.add(f.profileId)
                      : _selected.remove(f.profileId),
                ),
                secondary: ProfileAvatar(
                  name: f.name,
                  avatarUrl: f.avatarUrl,
                  avatarPreset: f.avatarPreset,
                  radius: 18,
                ),
                title: Text(f.name),
              ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('group-friends-add'),
            onPressed: _busy || _selected.isEmpty ? null : _add,
            child: Text(l10n.groupFriendsAdd(_selected.length)),
          ),
        ],
      ),
    );
  }
}
