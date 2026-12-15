/// Preisbänder für den Budget-Filter im Feed (wie `price_band` im Backend).
enum PriceBand {
  under25('lt_25'),
  from25to50('r25_50'),
  from50to100('r50_100'),
  over100('gte_100');

  const PriceBand(this.dbValue);

  final String dbValue;

  static PriceBand? fromDb(String? v) {
    for (final b in values) {
      if (b.dbValue == v) return b;
    }
    return null;
  }
}
