import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';

/// Compatibility names resolve to dashboard tokens; no legacy geometry remains.
abstract final class AppUi {
  static const pageInset = WfDashSpace.pageGutter;
  static const controlRadius = WfDashRadius.base;
  static const buttonRadius = WfDashRadius.base;
  static const cardRadius = WfDashRadius.base;
  static const sheetRadius = WfDashRadius.base;
  static const cardBorder = BorderSide(color: WfDashColors.cardBorder);
  static const cardShadow = WfDashShadows.card;
  static BoxDecoration cardDecoration() => DashVisitorVisuals.surface();
}
