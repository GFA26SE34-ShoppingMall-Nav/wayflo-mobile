import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';

/// Shared WayFlo geometry for map controls and overlays.
abstract final class MapGeometry {
  static const control = WayFloTokens.radiusControl;
  static const card = WayFloTokens.radiusCard;
  static const sheet = WayFloTokens.radiusSheet;
  static const shadow = [
    BoxShadow(
      color: WayFloTokens.shadowSubtle,
      blurRadius: 12,
      offset: Offset(0, 3),
    ),
  ];
  static BoxDecoration surface({
    double radius = WayFloTokens.radiusCardValue,
    bool floating = false,
  }) => BoxDecoration(
    color: WayFloTokens.bgPrimary,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: WayFloTokens.surfaceBorder),
    boxShadow: floating ? shadow : null,
  );
}

class MapText extends TextStyle {
  const MapText.caption({super.color})
    : super(
        fontFamily: WayFloTokens.fontFamily,
        fontSize: WayFloTypography.footnoteSize,
        height: 18 / 13,
        fontWeight: WayFloTypography.medium,
      );
  const MapText.body({super.color})
    : super(
        fontFamily: WayFloTokens.fontFamily,
        fontSize: WayFloTypography.bodySize,
        height: 22 / 16,
        fontWeight: WayFloTypography.regular,
      );
  const MapText.input({super.color})
    : super(
        fontFamily: WayFloTokens.fontFamily,
        fontSize: WayFloTypography.bodySize,
        height: 22 / 16,
        fontWeight: WayFloTypography.regular,
      );
  const MapText.button({super.color})
    : super(
        fontFamily: WayFloTokens.fontFamily,
        fontSize: WayFloTypography.bodySize,
        height: 22 / 16,
        fontWeight: WayFloTypography.semibold,
      );
  const MapText.cardTitle({super.color})
    : super(
        fontFamily: WayFloTokens.fontFamily,
        fontSize: WayFloTypography.headlineSize,
        height: 22 / 17,
        fontWeight: WayFloTypography.semibold,
      );
  const MapText.pageTitle({super.color})
    : super(
        fontFamily: WayFloTokens.fontFamily,
        fontSize: WayFloTypography.title1Size,
        height: 34 / 28,
        fontWeight: WayFloTypography.bold,
      );
}

/// Exact label roles retained from the approved map/search layouts.
/// Centralizing these does not change their rendered size, weight or color.
class MapLabelStyle extends TextStyle {
  const MapLabelStyle.buildingTitle()
    : super(
        fontSize: WayFloTypography.title2Size,
        fontWeight: WayFloTypography.bold,
        color: WfDashColors.text,
      );
  const MapLabelStyle.searchHint()
    : super(
        fontSize: WayFloTypography.bodySize,
        height: 22 / 16,
        color: WfDashColors.textSecondary,
      );
  const MapLabelStyle.sectionLabel()
    : super(
        fontSize: WayFloTypography.headlineSize,
        height: 22 / 17,
        fontWeight: WayFloTypography.semibold,
        color: WfDashColors.text,
      );
  const MapLabelStyle.resultCaption()
    : super(
        fontSize: WayFloTypography.footnoteSize,
        height: 18 / 13,
        fontWeight: WayFloTypography.regular,
        color: WfDashColors.textSecondary,
      );
  const MapLabelStyle.resultSection()
    : super(
        fontSize: WayFloTypography.headlineSize,
        height: 22 / 17,
        fontWeight: WayFloTypography.semibold,
        color: WfDashColors.text,
      );
  const MapLabelStyle.historyItem()
    : super(
        fontSize: WayFloTypography.calloutSize,
        height: 22 / 16,
        fontWeight: WayFloTypography.regular,
        color: WfDashColors.text,
      );
}
