import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/analytics/analytics.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/errors/app_failure_message.dart';
import '../../../core/format/money.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/widgets/empty_state.dart';
import '../../auth/data/auth_repository.dart';
import '../../profile/presentation/my_profiles_controller.dart';
import '../data/account_repository.dart';
import '../data/export_sharer.dart';
import '../domain/account.dart';

enum _Step { loading, info, blocked, reauth }

/// Konto löschen: was gelöscht wird, Bestätigung per Wort, bei Bedarf
/// erneute Anmeldung. Gruppen mit Geld, die ich organisiere, blockieren.
class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  var _step = _Step.loading;
  var _blockers = const <DeletionBlocker>[];
  Object? _loadError;
  var _busy = false;
  var _codeSent = false;
  final _confirm = TextEditingController();
  final _code = TextEditingController();

  AccountRepository get _repo => ref.read(accountRepositoryProvider);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _confirm.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _step = _Step.loading;
      _loadError = null;
    });
    try {
      final blockers = await _repo.deletionBlockers();
      if (!mounted) return;
      setState(() {
        _blockers = blockers;
        _step = blockers.isEmpty ? _Step.info : _Step.blocked;
      });
    } catch (e) {
      if (mounted) setState(() => _loadError = e);
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) showFailure(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final result = await _repo.deleteAccount();
    if (!mounted) return;
    switch (result) {
      case AccountDeleted():
        final l10n = AppLocalizations.of(context);
        final messenger = ScaffoldMessenger.of(context);
        ref.read(analyticsProvider).reset();
        await ref.read(activeProfileIdProvider.notifier).reset();
        try {
          await ref.read(authRepositoryProvider).signOut();
        } catch (_) {
          // Sitzung ist serverseitig schon weg
        }
        messenger.showSnackBar(SnackBar(content: Text(l10n.deleteDone)));
      case DeletionBlocked(:final blockers):
        setState(() {
          _blockers = blockers;
          _step = _Step.blocked;
        });
      case ReauthRequired():
        setState(() => _step = _Step.reauth);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final Widget body;
    if (_loadError != null) {
      body = EmptyState(
        icon: Icons.cloud_off,
        message: AppFailure.from(_loadError!).message(l10n),
        action: TextButton(onPressed: _load, child: Text(l10n.actionRetry)),
      );
    } else {
      body = switch (_step) {
        _Step.loading => const Center(child: CircularProgressIndicator()),
        _Step.blocked => _blocked(l10n),
        _Step.info => _info(l10n),
        _Step.reauth => _reauth(l10n),
      };
    }
    return Scaffold(
      appBar: AppBar(title: Text(l10n.deleteTitle)),
      body: SafeArea(child: body),
    );
  }

  Widget _blocked(AppLocalizations l10n) {
    final theme = Theme.of(context);
    return ListView(
      key: const Key('delete-blocked'),
      padding: const EdgeInsets.all(20),
      children: [
        Text(l10n.deleteBlockedTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(l10n.deleteBlockedBody),
        const SizedBox(height: 12),
        for (final b in _blockers)
          Card(
            child: ListTile(
              key: Key('blocker-${b.groupId}'),
              leading: const Icon(Icons.redeem),
              title: Text(b.title ?? l10n.deleteBlockerUntitled),
              subtitle: Text(
                b.reason == BlockReason.payoutPending
                    ? l10n.deleteBlockerPayout
                    : l10n.deleteBlockerMoney(
                        formatCentsIn(
                          context,
                          b.collectedCents,
                          currency: b.currency,
                        ),
                      ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(AppRoutes.group(b.groupId)),
            ),
          ),
      ],
    );
  }

  Widget _info(AppLocalizations l10n) {
    final theme = Theme.of(context);
    final word = l10n.deleteConfirmWord;
    final confirmed = _confirm.text.trim().toUpperCase() == word.toUpperCase();
    Widget bullet(IconData icon, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.error),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
    return ListView(
      key: const Key('delete-info'),
      padding: const EdgeInsets.all(20),
      children: [
        Text(l10n.deleteIntro, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        bullet(Icons.person_off_outlined, l10n.deleteItemProfile),
        bullet(Icons.child_care, l10n.deleteItemKids),
        bullet(Icons.videocam_off_outlined, l10n.deleteItemContent),
        bullet(Icons.speaker_notes_off_outlined, l10n.deleteItemChats),
        const SizedBox(height: 8),
        Text(l10n.deleteKept, style: theme.textTheme.bodySmall),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          key: const Key('delete-export'),
          icon: const Icon(Icons.download_outlined),
          label: Text(l10n.deleteExportFirst),
          onPressed: _busy
              ? null
              : () => _run(() async {
                  final json = await _repo.exportData();
                  await ref.read(exportSharerProvider)(
                    json,
                    l10n.settingsExportSubject,
                  );
                }),
        ),
        const SizedBox(height: 20),
        TextField(
          key: const Key('delete-confirm'),
          controller: _confirm,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(
            labelText: l10n.deleteConfirmLabel(word),
            border: const OutlineInputBorder(),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('delete-account'),
          style: FilledButton.styleFrom(
            backgroundColor: theme.colorScheme.error,
            foregroundColor: theme.colorScheme.onError,
          ),
          onPressed: confirmed && !_busy ? () => _run(_delete) : null,
          child: _busy
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l10n.deleteButton),
        ),
      ],
    );
  }

  Widget _reauth(AppLocalizations l10n) {
    final theme = Theme.of(context);
    final auth = ref.read(authRepositoryProvider);
    final email = _repo.email;
    return ListView(
      key: const Key('delete-reauth'),
      padding: const EdgeInsets.all(20),
      children: [
        Text(l10n.deleteReauthTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: 12),
        if (email != null) ...[
          Text(l10n.deleteReauthBody(email)),
          const SizedBox(height: 12),
          if (!_codeSent)
            FilledButton(
              key: const Key('reauth-send-code'),
              onPressed: _busy
                  ? null
                  : () => _run(() async {
                      await auth.sendEmailCode(email);
                      if (mounted) setState(() => _codeSent = true);
                    }),
              child: Text(l10n.deleteReauthSend),
            )
          else ...[
            TextField(
              key: const Key('reauth-code'),
              controller: _code,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              decoration: InputDecoration(
                labelText: l10n.deleteReauthCode,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('reauth-confirm'),
              style: FilledButton.styleFrom(
                backgroundColor: theme.colorScheme.error,
                foregroundColor: theme.colorScheme.onError,
              ),
              onPressed: _busy
                  ? null
                  : () => _run(() async {
                      await auth.verifyEmailCode(
                        email: email,
                        code: _code.text,
                      );
                      await _delete();
                    }),
              child: Text(l10n.deleteReauthConfirm),
            ),
          ],
        ],
        if (auth.appleAvailable) ...[
          const SizedBox(height: 12),
          OutlinedButton(
            key: const Key('reauth-apple'),
            onPressed: _busy
                ? null
                : () => _run(() async {
                    await auth.signInWithApple();
                    await _delete();
                  }),
            child: Text(l10n.deleteReauthApple),
          ),
        ],
        if (auth.googleAvailable) ...[
          const SizedBox(height: 12),
          OutlinedButton(
            key: const Key('reauth-google'),
            onPressed: _busy
                ? null
                : () => _run(() async {
                    await auth.signInWithGoogle();
                    await _delete();
                  }),
            child: Text(l10n.deleteReauthGoogle),
          ),
        ],
      ],
    );
  }
}
