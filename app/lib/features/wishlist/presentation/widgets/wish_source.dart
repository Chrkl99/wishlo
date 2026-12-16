import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../../core/errors/app_failure_message.dart';
import '../../domain/wish.dart';
import '../wishlist_controller.dart';

/// Antwort auf "Woher weißt du das?".
class WishSourceValue {
  const WishSourceValue(this.source, [this.name]);

  final WishSource source;

  /// Nur bei [WishSource.other].
  final String? name;
}

/// Anzeige-Text zur Herkunft eines Wunsches auf der Liste eines Profils
/// ohne App, z. B. "Mama hat es dir gesagt" oder "Sybille hat es Anna
/// gesagt". null, wenn nichts bekannt ist.
String? wishSourceText(AppLocalizations l10n, Wish wish, String ownerName) {
  final by = wish.addedByMe ? null : wish.addedByName;
  switch (wish.source) {
    case WishSource.said:
      return by == null
          ? l10n.wishSourceToYou(ownerName)
          : l10n.wishSourceToOther(ownerName, by);
    case WishSource.other:
      final who = wish.sourceName ?? '';
      return by == null
          ? l10n.wishSourceToYou(who)
          : l10n.wishSourceToOther(who, by);
    case WishSource.noticed:
      return by == null
          ? l10n.wishSourceNoticedYou
          : l10n.wishSourceNoticedOther(by);
    case null:
      return by == null ? null : l10n.wishSourceAddedBy(by);
  }
}

/// Fragt, woher man von dem Wunsch weiß. null = abgebrochen/später.
class WishSourceSheet extends StatefulWidget {
  const WishSourceSheet({required this.ownerName, this.initial, super.key});

  final String ownerName;
  final WishSourceValue? initial;

  static Future<WishSourceValue?> show(
    BuildContext context, {
    required String ownerName,
    WishSourceValue? initial,
  }) => showModalBottomSheet<WishSourceValue>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: WishSourceSheet(ownerName: ownerName, initial: initial),
    ),
  );

  @override
  State<WishSourceSheet> createState() => _WishSourceSheetState();
}

class _WishSourceSheetState extends State<WishSourceSheet> {
  late WishSource? _source = widget.initial?.source;
  late final _name = TextEditingController(text: widget.initial?.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _valid =>
      _source != null &&
      (_source != WishSource.other || _name.text.trim().isNotEmpty);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget option(WishSource s, String label, IconData icon) => Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: _source == s ? theme.colorScheme.primaryContainer : null,
      child: ListTile(
        key: Key('wish-source-${s.name}'),
        leading: Icon(icon),
        title: Text(label),
        trailing: _source == s
            ? Icon(Icons.check, color: theme.colorScheme.primary)
            : null,
        onTap: () => setState(() => _source = s),
      ),
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.wishSourceTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            l10n.wishSourceHint,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          option(
            WishSource.said,
            l10n.wishSourceSaid(widget.ownerName),
            Icons.record_voice_over_outlined,
          ),
          option(
            WishSource.noticed,
            l10n.wishSourceNoticed,
            Icons.visibility_outlined,
          ),
          option(WishSource.other, l10n.wishSourceOther, Icons.people_outline),
          if (_source == WishSource.other)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 8),
              child: TextField(
                key: const Key('wish-source-name'),
                controller: _name,
                autofocus: widget.initial?.source != WishSource.other,
                maxLength: 60,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: l10n.wishSourceOtherName,
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              TextButton(
                key: const Key('wish-source-later'),
                onPressed: () => Navigator.pop(context),
                child: Text(l10n.wishSourceLater),
              ),
              const Spacer(),
              FilledButton(
                key: const Key('wish-source-save'),
                onPressed: _valid
                    ? () => Navigator.pop(
                        context,
                        WishSourceValue(
                          _source!,
                          _source == WishSource.other
                              ? _name.text.trim()
                              : null,
                        ),
                      )
                    : null,
                child: Text(l10n.wishSourceSave),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Herkunft eines vorhandenen Wunsches nachtragen oder ändern.
Future<void> editWishSource(
  BuildContext context,
  WishItems controller,
  Wish wish,
  String ownerName,
) async {
  final v = await WishSourceSheet.show(
    context,
    ownerName: ownerName,
    initial: wish.source == null
        ? null
        : WishSourceValue(wish.source!, wish.sourceName),
  );
  if (v == null) return;
  try {
    await controller.setSource(wish.itemId, v.source, name: v.name);
  } catch (e) {
    if (context.mounted) showFailure(context, e);
  }
}
