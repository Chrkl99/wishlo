import '../../../../core/i18n/generated/app_localizations.dart';
import '../../domain/age_group.dart';

/// Anzeigenamen für Kategorien (slug aus der Datenbank -> i18n).
String categoryLabel(AppLocalizations l10n, String slug) => switch (slug) {
  'tech' => l10n.categoryTech,
  'home' => l10n.categoryHome,
  'kitchen' => l10n.categoryKitchen,
  'fashion' => l10n.categoryFashion,
  'beauty' => l10n.categoryBeauty,
  'sports' => l10n.categorySports,
  'outdoor' => l10n.categoryOutdoor,
  'books' => l10n.categoryBooks,
  'games' => l10n.categoryGames,
  'toys' => l10n.categoryToys,
  'music' => l10n.categoryMusic,
  'travel' => l10n.categoryTravel,
  'food_drink' => l10n.categoryFoodDrink,
  'diy' => l10n.categoryDiy,
  'pets' => l10n.categoryPets,
  'experiences' => l10n.categoryExperiences,
  _ => slug,
};

String ageGroupLabel(AppLocalizations l10n, AgeGroup group) => switch (group) {
  AgeGroup.age0to2 => l10n.ageGroup0to2,
  AgeGroup.age3to5 => l10n.ageGroup3to5,
  AgeGroup.age6to9 => l10n.ageGroup6to9,
  AgeGroup.age10to13 => l10n.ageGroup10to13,
  AgeGroup.age14to17 => l10n.ageGroup14to17,
};
