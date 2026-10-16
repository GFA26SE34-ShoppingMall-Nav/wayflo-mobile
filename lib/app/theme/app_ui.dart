import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'sky_visuals.dart';

/// Shared visual tokens for Visitor and Building Staff.
abstract final class AppUi {
  static const pageInset = 20.0;
  static const controlRadius = 14.0;
  static const buttonRadius = 9999.0;
  static const cardRadius = 20.0;
  static const sheetRadius = 28.0;
  static const cardBorder = BorderSide(color: AppColors.border);
  static const cardShadow = SkyVisuals.cardShadow;
  static BoxDecoration cardDecoration() =>
      SkyVisuals.surface(radius: cardRadius);
}
