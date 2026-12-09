import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/generated/app_localizations.dart';
import 'labels.dart';

/// Auswahl von Interessen als Chips mit Höchstzahl.
class InterestChips extends StatelessWidget {
  const InterestChips({
    required this.categories,
    required this.selected,
    required this.onChanged,
    this.max = 5,
    super.key,
  });

  final List<String> categories;
  final Set<String> selected;
  final int max;
  final ValueChanged<Set<String>> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final slug in categories)
          FilterChip(
            key: Key('interest-$slug'),
            label: Text(categoryLabel(l10n, slug)),
            selected: selected.contains(slug),
            onSelected: (on) {
              if (on && selected.length >= max) return;
              onChanged(
                on ? {...selected, slug} : ({...selected}..remove(slug)),
              );
            },
          ),
      ],
    );
  }
}
