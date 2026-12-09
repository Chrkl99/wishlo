import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'wishlo_theme.dart';

abstract final class AppTheme {
  static ThemeData light() => _build(
    ColorScheme.fromSeed(
      seedColor: AppColors.berry,
      primary: AppColors.berry,
      secondary: AppColors.apricot,
      surface: AppColors.cream,
      onSurface: AppColors.ink,
    ),
  );

  static ThemeData dark() => _build(
    ColorScheme.fromSeed(
      seedColor: AppColors.berry,
      brightness: Brightness.dark,
      primary: AppColors.berryDark,
      secondary: AppColors.apricot,
      surface: AppColors.night,
      surfaceContainer: AppColors.nightSurface,
    ),
  );

  static ThemeData _build(ColorScheme scheme) {
    final radius = BorderRadius.circular(WishloTheme.standard.cardRadius);
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      visualDensity: VisualDensity.standard,
      extensions: const [WishloTheme.standard],
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.secondary.withValues(alpha: 0.25),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        titleMedium: TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }
}
