import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/i18n/generated/app_localizations.dart';
import '../../../profile/domain/age_group.dart';
import '../../../profile/presentation/categories_provider.dart';
import '../../../profile/presentation/widgets/labels.dart';
import '../../domain/tagging.dart';
import '../upload_controller.dart';
import '../upload_labels.dart';

/// Schritt 4: Kategorie, Anlass, Altersgruppe, Preisspanne, Tags und die
/// Frage nach bezahlter Partnerschaft (Label "Werbung").
class DetailsStep extends ConsumerStatefulWidget {
  const DetailsStep({super.key});

  @override
  ConsumerState<DetailsStep> createState() => _DetailsStepState();
}

class _DetailsStepState extends ConsumerState<DetailsStep> {
  late final TextEditingController _tags;

  @override
  void initState() {
    super.initState();
    final tags = ref.read(uploadControllerProvider).draft.tags;
    _tags = TextEditingController(text: tags.map((t) => '#$t').join(' '));
  }

  @override
  void dispose() {
    _tags.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final draft = ref.watch(uploadControllerProvider.select((s) => s.draft));
    final controller = ref.read(uploadControllerProvider.notifier);
    final categories = ref.watch(categoriesProvider).value ?? const [];

    Widget section(String title, Widget child, {String? hint}) => Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleSmall),
          if (hint != null) Text(hint, style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        section(
          l10n.uploadCategoryLabel,
          DropdownButtonFormField<String>(
            key: const Key('upload-category'),
            initialValue: categories.contains(draft.categorySlug)
                ? draft.categorySlug
                : null,
            items: [
              for (final c in categories)
                DropdownMenuItem(value: c, child: Text(categoryLabel(l10n, c))),
            ],
            onChanged: controller.setCategory,
          ),
        ),
        section(
          l10n.uploadOccasionsLabel,
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final o in Occasion.values)
                FilterChip(
                  key: Key('occasion-${o.dbValue}'),
                  label: Text(occasionLabel(l10n, o)),
                  selected: draft.occasions.contains(o),
                  onSelected: (_) => controller.toggleOccasion(o),
                ),
            ],
          ),
        ),
        section(
          l10n.uploadAgeGroupsLabel,
          hint: l10n.uploadAgeGroupsHint,
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final g in AgeGroup.values)
                FilterChip(
                  key: Key('age-${g.dbValue}'),
                  label: Text(ageGroupLabel(l10n, g)),
                  selected: draft.ageGroups.contains(g),
                  onSelected: (_) => controller.toggleAgeGroup(g),
                ),
            ],
          ),
        ),
        section(
          l10n.uploadPriceRangeLabel,
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final r in PriceRange.values)
                ChoiceChip(
                  key: Key('price-${r.dbValue}'),
                  label: Text(priceRangeLabel(l10n, r)),
                  selected: draft.priceRange == r,
                  onSelected: (on) => controller.setPriceRange(on ? r : null),
                ),
            ],
          ),
        ),
        section(
          l10n.uploadTagsLabel,
          TextField(
            key: const Key('upload-tags'),
            controller: _tags,
            decoration: InputDecoration(
              hintText: l10n.uploadTagsHint,
              helperText: l10n.uploadTagsCount(draft.tags.length),
            ),
            onChanged: controller.setTags,
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.uploadAdQuestion, style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(l10n.uploadAdHint, style: theme.textTheme.bodySmall),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      key: const Key('ad-yes'),
                      label: Text(l10n.uploadAdYes),
                      selected: draft.isAd == true,
                      onSelected: (_) => controller.setAd(true),
                    ),
                    ChoiceChip(
                      key: const Key('ad-no'),
                      label: Text(l10n.uploadAdNo),
                      selected: draft.isAd == false,
                      onSelected: (_) => controller.setAd(false),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
