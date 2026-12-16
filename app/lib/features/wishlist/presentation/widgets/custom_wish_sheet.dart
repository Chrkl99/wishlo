import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../gift_group/domain/gift_group.dart';

typedef CustomWishValues = ({String title, String? note, int? priceCents});

/// Eigenen Wunsch als Text eintragen – für alles, was es nicht als Produkt gibt.
class CustomWishSheet extends StatefulWidget {
  const CustomWishSheet({super.key});

  static Future<CustomWishValues?> show(BuildContext context) =>
      showModalBottomSheet<CustomWishValues>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => const CustomWishSheet(),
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
          Text(l10n.wishCustomTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(l10n.wishCustomHint, style: theme.textTheme.bodySmall),
          const SizedBox(height: 16),
          TextField(
            key: const Key('custom-wish-title'),
            controller: _title,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l10n.wishCustomName,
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
