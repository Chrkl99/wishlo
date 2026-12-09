/// Anlässe und Preisspannen wie in der Datenbank (`public.occasion`,
/// `public.price_range`).
enum Occasion {
  birthday('birthday'),
  christmas('christmas'),
  easter('easter'),
  communion('communion'),
  wedding('wedding'),
  other('other');

  const Occasion(this.dbValue);

  final String dbValue;
}

enum PriceRange {
  under25('lt_25', 0, 2500),
  from25('r25_50', 2500, 5000),
  from50('r50_100', 5000, 10000),
  from100('r100_250', 10000, 25000),
  from250('gte_250', 25000, null);

  const PriceRange(this.dbValue, this.minCents, this.maxCents);

  final String dbValue;
  final int minCents;

  /// Obergrenze exklusiv; null = offen.
  final int? maxCents;

  /// Vorschlag aus dem günstigsten bekannten Preis eines Produkts.
  static PriceRange? forCents(int? cents) {
    if (cents == null || cents < 0) return null;
    for (final r in values) {
      if (cents >= r.minCents && (r.maxCents == null || cents < r.maxCents!)) {
        return r;
      }
    }
    return null;
  }
}

/// Tags aus freiem Text: Leerzeichen/Komma getrennt, `#` optional,
/// klein geschrieben, ohne Doppelte, höchstens [max] Stück à 30 Zeichen.
/// Das Backend bereinigt noch einmal verbindlich.
List<String> parseTags(String input, {int max = 10}) {
  final result = <String>[];
  for (final raw in input.split(RegExp(r'[\s,]+'))) {
    var tag = raw.replaceAll('#', '').trim().toLowerCase();
    if (tag.isEmpty) continue;
    if (tag.length > 30) tag = tag.substring(0, 30);
    if (!result.contains(tag)) result.add(tag);
    if (result.length == max) break;
  }
  return result;
}
