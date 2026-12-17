import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'wishlo_theme.dart';

/// Ruhiges, flaches Design: Inter, Neutraltöne, feine Linien statt
/// Schatten, ein Akzent. Keine eingefärbten Material-Flächen.
abstract final class AppTheme {
  static const _font = 'Inter';

  static ThemeData light() => _build(
    const ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.ink,
      onPrimary: Colors.white,
      primaryContainer: AppColors.surfaceHigh,
      onPrimaryContainer: AppColors.ink,
      secondary: AppColors.accent,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.accentSoft,
      onSecondaryContainer: Color(0xFF7A2415),
      tertiary: AppColors.success,
      onTertiary: Colors.white,
      tertiaryContainer: Color(0xFFDCEFE5),
      onTertiaryContainer: Color(0xFF14432F),
      error: Color(0xFFC4321F),
      onError: Colors.white,
      errorContainer: Color(0xFFFBE3DE),
      onErrorContainer: Color(0xFF6B1A0E),
      surface: AppColors.background,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.muted,
      surfaceContainerLowest: AppColors.surface,
      surfaceContainerLow: AppColors.surface,
      surfaceContainer: AppColors.surface,
      surfaceContainerHigh: AppColors.surfaceLow,
      surfaceContainerHighest: AppColors.surfaceHigh,
      surfaceTint: Colors.transparent,
      outline: AppColors.lineStrong,
      outlineVariant: AppColors.line,
      inverseSurface: AppColors.ink,
      onInverseSurface: AppColors.paper,
      inversePrimary: AppColors.paper,
      shadow: Colors.black,
      scrim: Colors.black,
    ),
  );

  static ThemeData dark() => _build(
    const ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.paper,
      onPrimary: AppColors.ink,
      primaryContainer: AppColors.nightHigh,
      onPrimaryContainer: AppColors.paper,
      secondary: Color(0xFFF07A64),
      onSecondary: AppColors.ink,
      secondaryContainer: Color(0xFF4A2219),
      onSecondaryContainer: Color(0xFFFBD5CC),
      tertiary: Color(0xFF6CC59C),
      onTertiary: AppColors.ink,
      tertiaryContainer: Color(0xFF173A2A),
      onTertiaryContainer: Color(0xFFCDEFDD),
      error: Color(0xFFF2826F),
      onError: AppColors.ink,
      errorContainer: Color(0xFF4F1A12),
      onErrorContainer: Color(0xFFFBD5CC),
      surface: AppColors.night,
      onSurface: AppColors.paper,
      onSurfaceVariant: Color(0xFFA3A39C),
      surfaceContainerLowest: AppColors.nightSurface,
      surfaceContainerLow: AppColors.nightSurface,
      surfaceContainer: AppColors.nightSurface,
      surfaceContainerHigh: AppColors.nightHigh,
      surfaceContainerHighest: Color(0xFF2F2F2C),
      surfaceTint: Colors.transparent,
      outline: Color(0xFF4A4A45),
      outlineVariant: AppColors.nightLine,
      inverseSurface: AppColors.paper,
      onInverseSurface: AppColors.ink,
      inversePrimary: AppColors.ink,
      shadow: Colors.black,
      scrim: Colors.black,
    ),
  );

  static ThemeData _build(ColorScheme s) {
    final dark = s.brightness == Brightness.dark;
    final cardRadius = BorderRadius.circular(WishloTheme.standard.cardRadius);
    const r12 = BorderRadius.all(Radius.circular(12));
    final hairline = BorderSide(color: s.outlineVariant);
    const buttonPadding = EdgeInsets.symmetric(horizontal: 20, vertical: 14);
    const buttonText = TextStyle(
      fontFamily: _font,
      fontSize: 14,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.1,
    );
    final base = ThemeData(
      brightness: s.brightness,
      fontFamily: _font,
    ).textTheme;
    final text = base
        .copyWith(
          displaySmall: base.displaySmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -1,
          ),
          headlineLarge: base.headlineLarge?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.8,
          ),
          headlineMedium: base.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
          ),
          headlineSmall: base.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
          ),
          titleLarge: base.titleLarge?.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
          titleMedium: base.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: -0.15,
          ),
          titleSmall: base.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: -0.05,
          ),
          bodyLarge: base.bodyLarge?.copyWith(letterSpacing: -0.1),
          bodyMedium: base.bodyMedium?.copyWith(letterSpacing: -0.05),
          labelLarge: base.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: -0.05,
          ),
          labelMedium: base.labelMedium?.copyWith(
            fontWeight: FontWeight.w500,
            letterSpacing: 0,
          ),
          labelSmall: base.labelSmall?.copyWith(
            fontWeight: FontWeight.w500,
            letterSpacing: 0.1,
          ),
        )
        .apply(bodyColor: s.onSurface, displayColor: s.onSurface);

    return ThemeData(
      colorScheme: s,
      fontFamily: _font,
      textTheme: text,
      scaffoldBackgroundColor: s.surface,
      canvasColor: s.surface,
      visualDensity: VisualDensity.standard,
      splashFactory: InkRipple.splashFactory,
      dividerColor: s.outlineVariant,
      extensions: const [WishloTheme.standard],
      appBarTheme: AppBarTheme(
        backgroundColor: s.surface,
        foregroundColor: s.onSurface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: false,
        titleSpacing: 16,
        systemOverlayStyle: dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        titleTextStyle: text.titleLarge?.copyWith(fontSize: 19),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        color: s.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: cardRadius, side: hairline),
      ),
      dividerTheme: DividerThemeData(
        color: s.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: s.onSurfaceVariant,
        titleTextStyle: text.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
        subtitleTextStyle: text.bodyMedium?.copyWith(color: s.onSurfaceVariant),
        minVerticalPadding: 12,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: const RoundedRectangleBorder(borderRadius: r12),
          padding: buttonPadding,
          textStyle: buttonText,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: const RoundedRectangleBorder(borderRadius: r12),
          padding: buttonPadding,
          textStyle: buttonText,
          foregroundColor: s.onSurface,
          side: BorderSide(color: s.outline),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: const RoundedRectangleBorder(borderRadius: r12),
          textStyle: buttonText,
          foregroundColor: s.onSurface,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          shape: const RoundedRectangleBorder(borderRadius: r12),
          padding: buttonPadding,
          textStyle: buttonText,
          backgroundColor: s.surfaceContainerHigh,
          foregroundColor: s.onSurface,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: s.onSurface),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: s.primary,
        foregroundColor: s.onPrimary,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: s.surfaceContainerHigh,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        hintStyle: text.bodyLarge?.copyWith(color: s.onSurfaceVariant),
        labelStyle: text.bodyLarge?.copyWith(color: s.onSurfaceVariant),
        floatingLabelStyle: text.bodyMedium?.copyWith(
          color: s.onSurface,
          fontWeight: FontWeight.w500,
        ),
        border: const OutlineInputBorder(
          borderRadius: r12,
          borderSide: BorderSide.none,
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: r12,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: r12,
          borderSide: BorderSide(color: s.onSurface, width: 1.2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: r12,
          borderSide: BorderSide(color: s.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: r12,
          borderSide: BorderSide(color: s.error, width: 1.2),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: s.surfaceContainerLowest,
        selectedColor: s.primary,
        secondarySelectedColor: s.primary,
        checkmarkColor: s.onPrimary,
        // Ausgewählt: heller Text auf dunklem Grund (sonst unlesbar)
        labelStyle: text.labelLarge?.copyWith(
          color: WidgetStateColor.resolveWith(
            (st) =>
                st.contains(WidgetState.selected) ? s.onPrimary : s.onSurface,
          ),
        ),
        secondaryLabelStyle: text.labelLarge?.copyWith(color: s.onPrimary),
        side: BorderSide(color: s.outlineVariant),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        showCheckmark: false,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          textStyle: text.labelLarge,
          side: BorderSide(color: s.outlineVariant),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (st) => st.contains(WidgetState.selected)
              ? s.onPrimary
              : s.onSurfaceVariant,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (st) => st.contains(WidgetState.selected)
              ? s.primary
              : s.surfaceContainerHighest,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (st) => st.contains(WidgetState.selected) ? s.primary : s.outline,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(5)),
        ),
        side: BorderSide(color: s.outline, width: 1.5),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: s.primary,
        linearTrackColor: s.surfaceContainerHighest,
        circularTrackColor: Colors.transparent,
        linearMinHeight: 6,
        borderRadius: const BorderRadius.all(Radius.circular(3)),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: s.primary,
        inactiveTrackColor: s.surfaceContainerHighest,
        thumbColor: s.primary,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: s.onSurface,
        unselectedLabelColor: s.onSurfaceVariant,
        labelStyle: text.titleSmall,
        unselectedLabelStyle: text.titleSmall?.copyWith(
          fontWeight: FontWeight.w500,
        ),
        indicatorColor: s.onSurface,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: s.outlineVariant,
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: s.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 64,
        indicatorColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (st) => IconThemeData(
            size: 24,
            color: st.contains(WidgetState.selected)
                ? s.onSurface
                : s.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (st) => text.labelSmall?.copyWith(
            fontSize: 11,
            fontWeight: st.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w500,
            color: st.contains(WidgetState.selected)
                ? s.onSurface
                : s.onSurfaceVariant,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: s.surfaceContainerLowest,
        modalBackgroundColor: s.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: true,
        dragHandleColor: s.outline,
        dragHandleSize: const Size(36, 4),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: s.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
        titleTextStyle: text.titleLarge,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: s.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: r12, side: hairline),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: s.inverseSurface,
        contentTextStyle: text.bodyMedium?.copyWith(color: s.onInverseSurface),
        actionTextColor: s.onInverseSurface,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: r12),
      ),
      badgeTheme: BadgeThemeData(
        backgroundColor: s.secondary,
        textColor: s.onSecondary,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: s.inverseSurface,
          borderRadius: const BorderRadius.all(Radius.circular(8)),
        ),
        textStyle: text.labelMedium?.copyWith(color: s.onInverseSurface),
      ),
    );
  }
}
