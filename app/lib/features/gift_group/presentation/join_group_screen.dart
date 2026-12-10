import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/app_failure_message.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/snack.dart';
import '../domain/gift_group.dart';
import 'gift_group_controller.dart';
import 'widgets/group_widgets.dart';

/// Einladungslink `/g/<token>`: kurze Vorschau, dann mitmachen.
class JoinGroupScreen extends ConsumerStatefulWidget {
  const JoinGroupScreen({required this.token, super.key});

  final String token;

  @override
  ConsumerState<JoinGroupScreen> createState() => _JoinGroupScreenState();
}

class _JoinGroupScreenState extends ConsumerState<JoinGroupScreen> {
  var _busy = false;

  void _close() {
    final router = GoRouter.of(context);
    router.canPop() ? router.pop() : router.go(AppRoutes.groups);
  }

  Future<void> _join() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final id = await ref
          .read(giftGroupActionsProvider.notifier)
          .join(inviteToken: widget.token);
      if (mounted) context.pushReplacement(AppRoutes.group(id));
    } on ConflictFailure catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        showSnack(context, l10n.joinGroupClosed);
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
    final invite = ref.watch(groupInviteProvider(widget.token));

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.joinGroupTitle),
        leading: IconButton(
          key: const Key('join-close'),
          icon: const Icon(Icons.close),
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: _close,
        ),
      ),
      body: invite.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off,
          message: AppFailure.from(e).message(l10n),
          action: FilledButton(
            onPressed: () => ref.invalidate(groupInviteProvider(widget.token)),
            child: Text(l10n.actionRetry),
          ),
        ),
        data: (inv) {
          if (inv == null) {
            return EmptyState(
              key: const Key('join-gone'),
              icon: Icons.link_off,
              message: l10n.joinGroupGone,
            );
          }
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Center(child: GroupImage(url: inv.productImageUrl, size: 120)),
              const SizedBox(height: 16),
              Text(
                inv.displayTitle ?? l10n.groupGiftFor(inv.recipientName),
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.joinGroupIntro(inv.organizerName ?? '', inv.recipientName),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              GroupProgress(
                collectedCents: inv.collectedCents,
                targetCents: inv.targetCents,
                deadline: inv.deadline,
                status: inv.status,
              ),
              const SizedBox(height: 4),
              Text(
                l10n.joinGroupMembers(inv.membersCount),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 24),
              if (inv.isMember)
                FilledButton(
                  key: const Key('join-open'),
                  onPressed: () =>
                      context.pushReplacement(AppRoutes.group(inv.groupId)),
                  child: Text(l10n.joinGroupOpen),
                )
              else if (inv.status == GroupStatus.open)
                FilledButton.icon(
                  key: const Key('join-group'),
                  onPressed: _busy ? null : _join,
                  icon: const Icon(Icons.group_add),
                  label: Text(l10n.joinGroupJoin),
                )
              else
                Text(
                  l10n.joinGroupClosed,
                  key: const Key('join-closed'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleSmall,
                ),
            ],
          );
        },
      ),
    );
  }
}
