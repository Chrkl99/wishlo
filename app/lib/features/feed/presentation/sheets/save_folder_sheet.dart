import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure_message.dart';
import '../../../../core/i18n/generated/app_localizations.dart';
import '../../data/feed_repository.dart';
import '../../domain/feed_item.dart';
import '../feed_controller.dart';

/// Ordner wählen oder anlegen. Liefert den gewählten Ordner
/// (`null` = ohne Ordner) oder gar nichts bei Abbruch.
Future<({SaveFolder? folder})?> chooseSaveFolder(
  BuildContext context,
  String profileId,
) => showModalBottomSheet<({SaveFolder? folder})>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (_) => _SaveFolderSheet(profileId: profileId),
);

class _SaveFolderSheet extends ConsumerStatefulWidget {
  const _SaveFolderSheet({required this.profileId});

  final String profileId;

  @override
  ConsumerState<_SaveFolderSheet> createState() => _SaveFolderSheetState();
}

class _SaveFolderSheetState extends ConsumerState<_SaveFolderSheet> {
  final _name = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    if (name.isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      final folder = await ref
          .read(feedRepositoryProvider)
          .createFolder(widget.profileId, name);
      ref.invalidate(saveFoldersProvider(widget.profileId));
      if (mounted) Navigator.of(context).pop((folder: folder));
    } catch (e) {
      if (mounted) showFailure(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final folders = ref.watch(saveFoldersProvider(widget.profileId));
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                l10n.foldersTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.bookmark_outline),
              title: Text(l10n.foldersNone),
              onTap: () => Navigator.of(context).pop((folder: null)),
            ),
            ...switch (folders) {
              AsyncData(:final value) => [
                for (final f in value)
                  ListTile(
                    key: Key('folder-${f.id}'),
                    leading: const Icon(Icons.folder_outlined),
                    title: Text(f.name),
                    onTap: () => Navigator.of(context).pop((folder: f)),
                  ),
              ],
              AsyncError() => [ListTile(title: Text(l10n.errorGeneric))],
              _ => [const LinearProgressIndicator()],
            },
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('folder-name'),
                      controller: _name,
                      maxLength: 60,
                      decoration: InputDecoration(
                        hintText: l10n.foldersNewHint,
                        counterText: '',
                      ),
                      onSubmitted: (_) => _create(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    key: const Key('folder-create'),
                    onPressed: _busy ? null : _create,
                    child: Text(l10n.foldersCreate),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
