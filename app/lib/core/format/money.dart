import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Formatiert einen Betrag in Cent, z. B. 12994 -> "129,94 €".
String formatCents(int cents, {String currency = 'EUR', String? locale}) {
  final format = NumberFormat.simpleCurrency(
    locale: locale ?? Intl.getCurrentLocale(),
    name: currency,
  );
  return format.format(cents / 100);
}

/// Wie [formatCents], in der Sprache der App.
String formatCentsIn(
  BuildContext context,
  int cents, {
  String currency = 'EUR',
}) => formatCents(
  cents,
  currency: currency,
  locale: Localizations.localeOf(context).toLanguageTag(),
);
