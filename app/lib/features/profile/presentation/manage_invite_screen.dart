import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure_message.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../data/profile_repository.dart';
import 'my_profiles_controller.dart';

/// Einladungslink `/m/<token>`: ein Kinder- oder Kontaktprofil mitpflegen.
class ManageInviteScreen extends ConsumerStatefulWidget {
  const ManageInviteScreen({required this.token, super.key});

  final String token;

  @override
  ConsumerState<ManageInviteScreen> createState() => _ManageInviteScreenState();
}

class _ManageInviteScreenState extends ConsumerState<ManageInviteScreen> {
  var _busy = false;

  void _close() {
    final router = GoRouter.of(context);
    router.canPop() ? router.pop() : router.go(AppRoutes.profile);
  }

  Future<void> _accept() async {
    setState(() => _busy = true);
    try {
      final id = await ref
          .read(profileRepositoryProvider)
          .acceptManageInvite(widget.token);
      await ref.read(myProfilesControllerProvider.notifier).reload();
      if (mounted) context.pushReplacement(AppRoutes.person(id));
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
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.manageInviteTitle),
        leading: IconButton(
          key: const Key('manage-close'),
          icon: const Icon(Icons.close),
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: _close,
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                Icons.diversity_1_outlined,
                size: 48,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 16),
              Text(
                l10n.manageInviteText,
                style: theme.textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              FilledButton(
                key: const Key('manage-accept'),
                onPressed: _busy ? null : _accept,
                child: Text(l10n.manageInviteAccept),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
