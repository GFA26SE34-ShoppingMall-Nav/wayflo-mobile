import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Shared visual tokens for Visitor and Building Staff.
abstract final class AppUi {
  static const pageInset = 20.0;
  static const controlRadius = 14.0;
  static const cardRadius = 20.0;
  static const sheetRadius = 28.0;
  static const cardBorder = BorderSide(color: AppColors.border);
  static const cardShadow = [
    BoxShadow(color: Color(0x0607172E), blurRadius: 16, offset: Offset(0, 4)),
  ];
  static BoxDecoration cardDecoration() => BoxDecoration(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(cardRadius),
    border: Border.all(color: AppColors.border),
    boxShadow: cardShadow,
  );
}
