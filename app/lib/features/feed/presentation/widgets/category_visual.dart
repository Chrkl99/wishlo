import 'package:material_ui/material_ui.dart';

/// Symbol und Farbverlauf je Kategorie – Platzhalter für fehlende Bilder
/// und solange ein Video lädt.
IconData categoryIcon(String? slug) => switch (slug) {
  'tech' => Icons.devices_other,
  'home' => Icons.chair_outlined,
  'kitchen' => Icons.coffee_maker_outlined,
  'fashion' => Icons.checkroom,
  'beauty' => Icons.spa_outlined,
  'sports' => Icons.sports_tennis,
  'outdoor' => Icons.hiking,
  'books' => Icons.menu_book,
  'games' => Icons.extension_outlined,
  'toys' => Icons.toys_outlined,
  'music' => Icons.headphones,
  'travel' => Icons.luggage_outlined,
  'food_drink' => Icons.local_cafe_outlined,
  'diy' => Icons.handyman_outlined,
  'pets' => Icons.pets,
  'experiences' => Icons.confirmation_number_outlined,
  _ => Icons.card_giftcard,
};

List<Color> categoryGradient(String? slug) {
  final hue = ((slug ?? 'gift').hashCode % 360).abs().toDouble();
  // Gedeckte, fast neutrale Töne: ein Hauch Farbe je Kategorie
  return [
    HSLColor.fromAHSL(1, hue, 0.08, 0.30).toColor(),
    HSLColor.fromAHSL(1, (hue + 20) % 360, 0.06, 0.13).toColor(),
  ];
}

/// Helle, ruhige Fläche je Kategorie für Vorschaubilder auf hellem Grund.
Color categoryTint(String? slug) {
  final hue = ((slug ?? 'gift').hashCode % 360).abs().toDouble();
  return HSLColor.fromAHSL(1, hue, 0.14, 0.90).toColor();
}

/// Platzhalter mit Kategorie-Symbol. [dark] für Videoflächen, sonst hell.
class CategoryTile extends StatelessWidget {
  const CategoryTile({
    required this.slug,
    this.iconSize = 26,
    this.dark = false,
    super.key,
  });

  final String? slug;
  final double iconSize;
  final bool dark;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: dark
        ? BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: categoryGradient(slug),
            ),
          )
        : BoxDecoration(color: categoryTint(slug)),
    child: Center(
      child: Icon(
        categoryIcon(slug),
        color: dark ? Colors.white60 : const Color(0x8C141413),
        size: iconSize,
      ),
    ),
  );
}
