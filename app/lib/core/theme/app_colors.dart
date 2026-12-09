import 'package:flutter/widgets.dart';

/// Wishlo-Farbpalette: eigenes Design (Beere + Aprikose auf warmem Creme).
abstract final class AppColors {
  static const berry = Color(0xFF8C2F6B);
  static const berryDark = Color(0xFFE59AC8);
  static const apricot = Color(0xFFFF8A5B);
  static const cream = Color(0xFFFFF8F2);
  static const ink = Color(0xFF1F1A24);
  static const night = Color(0xFF16121A);
  static const nightSurface = Color(0xFF221C27);

  /// Rahmen, wenn ein Kinderprofil aktiv ist ("du likst gerade für Ben").
  static const kidModeFrame = Color(0xFF1FB5A8);

  /// Label "Werbung" bei bezahlten Partnerschaften.
  static const adLabel = Color(0xFFF2C14E);
}
