import 'package:material_ui/material_ui.dart';

/// Kurze Bestätigung unten (ersetzt eine noch sichtbare Meldung).
void showSnack(BuildContext context, String message, {SnackBarAction? action}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), action: action));
}
