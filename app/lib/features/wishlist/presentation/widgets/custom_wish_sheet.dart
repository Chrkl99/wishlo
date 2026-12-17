import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../gift_group/domain/gift_group.dart';

typedef CustomWishValues = ({String title, String? note, int? priceCents});

/// Eigenen Wunsch als Text eintragen – für alles, was es nicht als Produkt gibt.
class CustomWishSheet extends StatefulWidget {
  const CustomWishSheet({this.forName, super.key});

  /// Wunsch für jemand anderen (Profil ohne App): Texte in der 3. Person.
  final String? forName;

  static Future<CustomWishValues?> show(
    BuildContext context, {
    String? forName,
  }) => showModalBottomSheet<CustomWishValues>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => CustomWishSheet(forName: forName),
  );

  @override
  State<CustomWishSheet> createState() => _CustomWishSheetState();
}

class _CustomWishSheetState extends State<CustomWishSheet> {
  final _title = TextEditingController();
  final _note = TextEditingController();
  final _price = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    _price.dispose();
    super.dispose();
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) return;
    final note = _note.text.trim();
    Navigator.of(context).pop((
      title: title,
      note: note.isEmpty ? null : note,
      priceCents: parseEuroToCents(_price.text),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final other = widget.forName;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            other == null
                ? l10n.wishCustomTitle
                : l10n.wishCustomTitleFor(other),
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            other == null ? l10n.wishCustomHint : l10n.wishCustomHintFor(other),
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('custom-wish-title'),
            controller: _title,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: other == null
                  ? l10n.wishCustomName
                  : l10n.wishCustomNameFor(other),
              hintText: l10n.wishCustomNameHint,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('custom-wish-note'),
            controller: _note,
            minLines: 1,
            maxLines: 3,
            decoration: InputDecoration(labelText: l10n.wishCustomNote),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('custom-wish-price'),
            controller: _price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: l10n.wishCustomPrice),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            key: const Key('custom-wish-save'),
            onPressed: _title.text.trim().isEmpty ? null : _save,
            icon: const Icon(Icons.add),
            label: Text(l10n.wishCustomSave),
          ),
        ],
      ),
    );
  }
}
