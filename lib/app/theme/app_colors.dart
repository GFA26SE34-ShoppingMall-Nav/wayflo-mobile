import 'package:flutter/material.dart';
import 'wayflo_dash_tokens.dart';

abstract final class AppColors {
  static const primary = WfDashColors.primary;
  static const primaryStrong = WfDashColors.actionTo;
  static const primaryDisabled = WfDashButtons.disabledBackground;

  static const background = WfDashColors.background;
  static const surface = Colors.white;
  static const surfaceSoft = WfDashColors.tint50;
  static const selected = WfDashColors.selectedBackground;

  static const textPrimary = WfDashColors.text;
  static const textSecondary = WfDashColors.textSecondary;
  static const textMuted = WfDashColors.textSecondary;
  static const hint = WfDashInput.placeholder;

  static const border = WfDashColors.cardBorder;
  static const divider = WfDashColors.cardBorder;

  static const success = WfDashColors.success;
  static const warning = WfDashSemantic.warningText;
  static const error = WfDashColors.danger;
  static const google = Color(0xFF4285F4);
}
