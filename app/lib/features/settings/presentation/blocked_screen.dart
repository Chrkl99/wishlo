import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/app_failure_message.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../../chat/presentation/chat_controller.dart';

/// Blockierte Personen, mit „Blockierung aufheben“.
class BlockedScreen extends ConsumerWidget {
  const BlockedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(blockedProfilesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsBlocked)),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off,
          message: AppFailure.from(e).message(l10n),
        ),
        data: (list) => list.isEmpty
            ? EmptyState(icon: Icons.block, message: l10n.settingsBlockedEmpty)
            : ListView(
                children: [
                  for (final p in list)
                    ListTile(
                      key: Key('blocked-${p.id}'),
                      leading: ProfileAvatar(
                        name: p.name,
                        avatarUrl: p.avatarUrl,
                        avatarPreset: p.avatarPreset,
                      ),
                      title: Text(p.name),
                      subtitle: p.handle == null ? null : Text('@${p.handle}'),
                      trailing: TextButton(
                        key: Key('unblock-${p.id}'),
                        onPressed: () async {
                          try {
                            await ref
                                .read(chatActionsProvider.notifier)
                                .unblock(p.id);
                          } catch (e) {
                            if (context.mounted) showFailure(context, e);
                          }
                        },
                        child: Text(l10n.chatUnblock),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
