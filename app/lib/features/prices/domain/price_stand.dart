import '../../../core/i18n/generated/app_localizations.dart';

/// "Preis von heute" (im Feed kurz: "Stand: heute") oder "Stand: 14.12.2026".
/// Einen alten Preis liefert das Backend gar nicht erst aus.
String priceStandLabel(
  AppLocalizations l10n,
  bool isToday,
  DateTime? fetchedAt, {
  bool short = false,
}) {
  if (isToday || fetchedAt == null) {
    return short ? l10n.priceStandToday : l10n.priceToday;
  }
  return l10n.offersUpdatedDate(fetchedAt.toLocal());
}

/// Ob ein Zeitpunkt heute ist (Ortszeit des Geräts).
bool isSameDay(DateTime a, DateTime b) {
  final x = a.toLocal(), y = b.toLocal();
  return x.year == y.year && x.month == y.month && x.day == y.day;
}
