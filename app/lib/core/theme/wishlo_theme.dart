import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// App-spezifische Design-Tokens, die Material nicht abdeckt.
@immutable
class WishloTheme extends ThemeExtension<WishloTheme> {
  const WishloTheme({
    required this.kidModeFrame,
    required this.adLabel,
    required this.kidModeFrameWidth,
    required this.cardRadius,
  });

  final Color kidModeFrame;
  final Color adLabel;
  final double kidModeFrameWidth;
  final double cardRadius;

  static const standard = WishloTheme(
    kidModeFrame: AppColors.kidModeFrame,
    adLabel: AppColors.adLabel,
    kidModeFrameWidth: 4,
    cardRadius: 20,
  );

  static WishloTheme of(BuildContext context) =>
      Theme.of(context).extension<WishloTheme>() ?? standard;

  @override
  WishloTheme copyWith({
    Color? kidModeFrame,
    Color? adLabel,
    double? kidModeFrameWidth,
    double? cardRadius,
  }) {
    return WishloTheme(
      kidModeFrame: kidModeFrame ?? this.kidModeFrame,
      adLabel: adLabel ?? this.adLabel,
      kidModeFrameWidth: kidModeFrameWidth ?? this.kidModeFrameWidth,
      cardRadius: cardRadius ?? this.cardRadius,
    );
  }

  @override
  WishloTheme lerp(WishloTheme? other, double t) {
    if (other == null) return this;
    return WishloTheme(
      kidModeFrame: Color.lerp(kidModeFrame, other.kidModeFrame, t)!,
      adLabel: Color.lerp(adLabel, other.adLabel, t)!,
      kidModeFrameWidth:
          kidModeFrameWidth + (other.kidModeFrameWidth - kidModeFrameWidth) * t,
      cardRadius: cardRadius + (other.cardRadius - cardRadius) * t,
    );
  }
}
