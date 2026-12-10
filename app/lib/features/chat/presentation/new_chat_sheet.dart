import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure_message.dart';
import '../../../core/i18n/generated/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../../profile/domain/friend.dart';
import '../../profile/presentation/friends_controller.dart';
import 'chat_controller.dart';

/// Freunde auswählen: eine Person = Einzelchat, mehrere = Gruppe mit Namen.
/// Mit [excludeIds] und [onPicked] auch zum Hinzufügen in einen Gruppenchat.
class NewChatSheet extends ConsumerStatefulWidget {
  const NewChatSheet({this.excludeIds = const {}, this.onPicked, super.key});

  final Set<String> excludeIds;

  /// Statt einen Chat zu starten: Auswahl zurückgeben.
  final Future<void> Function(List<String> ids)? onPicked;

  static Future<void> show(
    BuildContext context, {
    Set<String> excludeIds = const {},
    Future<void> Function(List<String> ids)? onPicked,
  }) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: NewChatSheet(excludeIds: excludeIds, onPicked: onPicked),
    ),
  );

  @override
  ConsumerState<NewChatSheet> createState() => _NewChatSheetState();
}

class _NewChatSheetState extends ConsumerState<NewChatSheet> {
  final _selected = <String>{};
  final _title = TextEditingController();
  var _busy = false;

  bool get _group => widget.onPicked == null && _selected.length > 1;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    setState(() => _busy = true);
    final router = GoRouter.of(context);
    final navigator = Navigator.of(context);
    try {
      if (widget.onPicked != null) {
        await widget.onPicked!(_selected.toList());
        navigator.pop();
        return;
      }
      final actions = ref.read(chatActionsProvider.notifier);
      final id = _group
          ? await actions.createGroup(_title.text.trim(), _selected.toList())
          : await actions.startDirect(_selected.single);
      navigator.pop();
      await router.push(AppRoutes.chat(id));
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
    final async = ref.watch(friendsControllerProvider);
    final friends = (async.value?.friends ?? const <FriendSummary>[])
        .where((f) => !widget.excludeIds.contains(f.profileId))
        .toList();
    final ready =
        _selected.isNotEmpty &&
        !_busy &&
        (!_group || _title.text.trim().isNotEmpty);
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.75,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            child: Text(
              widget.onPicked == null ? l10n.chatNewTitle : l10n.chatAddMembers,
              style: theme.textTheme.titleLarge,
            ),
          ),
          if (widget.onPicked == null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(l10n.chatNewHint, style: theme.textTheme.bodySmall),
            ),
          if (_group)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: TextField(
                key: const Key('chat-group-title'),
                controller: _title,
                maxLength: 80,
                decoration: InputDecoration(labelText: l10n.chatNewGroupName),
                onChanged: (_) => setState(() {}),
              ),
            ),
          Expanded(
            child: async.isLoading && async.value == null
                ? const Center(child: CircularProgressIndicator())
                : friends.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        l10n.chatNewNoFriends,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : ListView(
                    children: [
                      for (final f in friends)
                        CheckboxListTile(
                          key: Key('chat-pick-${f.profileId}'),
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
                          ),
                          title: Text(f.name),
                          subtitle: f.handle == null
                              ? null
                              : Text('@${f.handle}'),
                        ),
                    ],
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: FilledButton(
              key: const Key('chat-new-go'),
              onPressed: ready ? _go : null,
              child: Text(
                widget.onPicked != null
                    ? l10n.chatAddMembers
                    : _group
                    ? l10n.chatNewStartGroup
                    : l10n.chatNewStart,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
