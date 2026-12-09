/// Produkt, das mit einem Video verknüpft wird (aus Suche, Link oder EAN).
class UploadProduct {
  const UploadProduct({
    required this.id,
    required this.title,
    this.brand,
    this.imageUrl,
    this.gtin,
    this.categorySlug,
    this.priceFromCents,
  });

  final String id;
  final String title;
  final String? brand;
  final String? imageUrl;
  final String? gtin;
  final String? categorySlug;
  final int? priceFromCents;

  factory UploadProduct.fromJson(Map<String, dynamic> json) => UploadProduct(
    id: json['id'] as String,
    title: json['title'] as String,
    brand: json['brand'] as String?,
    imageUrl: json['image_url'] as String?,
    gtin: json['gtin'] as String?,
    categorySlug: json['category_slug'] as String?,
    priceFromCents: json['price_from_cents'] as int?,
  );

  @override
  bool operator ==(Object other) => other is UploadProduct && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Prüft eine EAN/GTIN (8, 12, 13 oder 14 Ziffern) samt Prüfziffer.
bool isValidGtin(String input) {
  final digits = input.replaceAll(RegExp(r'[\s-]'), '');
  if (!RegExp(r'^(\d{8}|\d{12,14})$').hasMatch(digits)) return false;
  var sum = 0;
  for (var i = 0; i < digits.length - 1; i++) {
    final d = int.parse(digits[digits.length - 2 - i]);
    sum += i.isEven ? d * 3 : d;
  }
  return (10 - sum % 10) % 10 == int.parse(digits[digits.length - 1]);
}
