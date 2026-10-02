import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';

abstract final class AppTextStyles {
  static const pageTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 28,
    height: 1.15,
    fontWeight: FontWeight.w900,
  );

  static const sectionTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 15,
    fontWeight: FontWeight.w700,
  );

  static const body = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 14,
    height: 1.5,
  );

  static const caption = TextStyle(color: AppColors.textMuted, fontSize: 12);
}
