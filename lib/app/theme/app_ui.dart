import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';

/// Compatibility names resolve to dashboard tokens; no legacy geometry remains.
abstract final class AppUi {
  static const pageInset = WayFloTokens.pageInset;
  static const controlRadius = WayFloTokens.radiusControlValue;
  static const buttonRadius = WayFloTokens.radiusButtonValue;
  static const cardRadius = WayFloTokens.radiusCardValue;
  static const sheetRadius = WayFloTokens.radiusSheetValue;
  static const cardBorder = BorderSide(color: WayFloTokens.borderSubtle);
  static const cardShadow = WayFloTokens.shadowSoft;
  static BoxDecoration cardDecoration() => DashVisitorVisuals.surface();
}
