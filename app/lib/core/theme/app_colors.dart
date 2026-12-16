import 'package:flutter/widgets.dart';

/// Wishlo-Farbpalette: ruhige Neutraltöne (warmes Off-White, Tinte) und
/// ein einziger, sparsam eingesetzter Akzent (Koralle) für Herz und
/// Hervorhebungen.
abstract final class AppColors {
  // Hell
  static const ink = Color(0xFF141413);
  static const inkSoft = Color(0xFF3A3A37);
  static const muted = Color(0xFF6E6E68);
  static const background = Color(0xFFF7F6F3);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceLow = Color(0xFFF2F1ED);
  static const surfaceHigh = Color(0xFFEAE9E4);
  static const line = Color(0xFFE4E3DE);
  static const lineStrong = Color(0xFFCFCEC8);

  // Dunkel
  static const night = Color(0xFF0F0F0E);
  static const nightSurface = Color(0xFF1A1A19);
  static const nightHigh = Color(0xFF262624);
  static const nightLine = Color(0xFF33332F);
  static const paper = Color(0xFFF4F3EF);

  /// Akzent: Herz, Hinweise, aktive Markierungen.
  static const accent = Color(0xFFE2553E);
  static const accentSoft = Color(0xFFFBE7E2);

  /// Erfolg (z. B. Ziel erreicht).
  static const success = Color(0xFF2E7D5B);

  /// Rahmen, wenn ein Kinderprofil aktiv ist ("du likst gerade für Ben").
  static const kidModeFrame = Color(0xFF3AA597);

  /// Label "Werbung" bei bezahlten Partnerschaften.
  static const adLabel = Color(0xFFF1D68A);
}
