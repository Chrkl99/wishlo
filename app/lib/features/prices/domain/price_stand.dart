import '../../../core/i18n/generated/app_localizations.dart';

/// "Preis von heute" oder "Stand: 14.12.2026". Ohne Stand kein Text – einen
/// alten Preis liefert das Backend gar nicht erst aus.
String priceStandLabel(
  AppLocalizations l10n,
  bool isToday,
  DateTime? fetchedAt,
) {
  if (isToday || fetchedAt == null) return l10n.priceToday;
  return l10n.offersUpdatedDate(fetchedAt.toLocal());
}

/// Ob ein Zeitpunkt heute ist (Ortszeit des Geräts).
bool isSameDay(DateTime a, DateTime b) {
  final x = a.toLocal(), y = b.toLocal();
  return x.year == y.year && x.month == y.month && x.day == y.day;
}
