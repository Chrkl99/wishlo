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
  return [
    HSLColor.fromAHSL(1, hue, 0.45, 0.32).toColor(),
    HSLColor.fromAHSL(1, (hue + 40) % 360, 0.55, 0.18).toColor(),
  ];
}

class CategoryTile extends StatelessWidget {
  const CategoryTile({required this.slug, this.iconSize = 26, super.key});

  final String? slug;
  final double iconSize;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: categoryGradient(slug),
      ),
    ),
    child: Center(
      child: Icon(categoryIcon(slug), color: Colors.white70, size: iconSize),
    ),
  );
}
