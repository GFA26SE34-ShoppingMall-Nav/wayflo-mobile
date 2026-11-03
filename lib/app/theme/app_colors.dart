import 'package:flutter/material.dart';
import 'wayflo_dash_tokens.dart';

abstract final class AppColors {
  static const primary = WayFloTokens.actionBlue;
  static const primaryStrong = WayFloTokens.actionBlue;
  static const primaryDisabled = WayFloTokens.disabled;

  static const background = WayFloTokens.bgSecondary;
  static const surface = WayFloTokens.bgPrimary;
  static const surfaceSoft = WayFloTokens.bgTint;
  static const selected = Color(0x1F007AFF);

  static const textPrimary = WayFloTokens.textPrimary;
  static const textSecondary = WayFloTokens.textSecondary;
  static const textMuted = WayFloTokens.textTertiary;
  static const hint = WayFloTokens.placeholder;

  static const border = WayFloTokens.borderSubtle;
  static const divider = WayFloTokens.separator;

  static const success = WayFloTokens.success;
  static const warning = WayFloTokens.warning;
  static const error = WayFloTokens.destructive;
  static const google = Color(0xFF4285F4);
}
