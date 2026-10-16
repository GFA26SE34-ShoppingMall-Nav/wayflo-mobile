import 'package:flutter/material.dart';
import 'wayflo_design_tokens.dart';

abstract final class AppColors {
  static const primary = WfColors.actionPrimary;
  static const primaryStrong = WfColors.actionPressed;
  static const primaryDisabled = WfColors.actionDisabled;

  static const background = WfColors.backgroundPage;
  static const surface = Colors.white;
  static const surfaceSoft = WfColors.backgroundSubtle;
  static const selected = WfColors.backgroundSelected;

  static const textPrimary = WfColors.textHeading;
  static const textSecondary = WfColors.textSecondary;
  static const textMuted = WfColors.textMuted;
  static const hint = WfColors.textPlaceholder;

  static const border = WfColors.borderDefault;
  static const divider = WfColors.borderSubtle;

  static const success = WfColors.statusSuccess;
  static const warning = WfColors.statusWarning;
  static const error = WfColors.statusDanger;
  static const google = Color(0xFF4285F4);
}
