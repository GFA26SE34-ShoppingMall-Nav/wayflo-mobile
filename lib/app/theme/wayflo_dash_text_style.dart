import 'package:flutter/material.dart';
import 'wayflo_dash_tokens.dart';

/// Const compatibility constructors matching WayFloTypography roles exactly.
class WfDashTextStyle extends TextStyle {
  const WfDashTextStyle.body({super.color})
    : super(
        fontFamily: WayFloTokens.fontFamily,
        fontSize: WayFloTypography.bodySize,
        height: 22 / 16,
        fontWeight: WayFloTypography.regular,
      );
  const WfDashTextStyle.button({super.color})
    : super(
        fontFamily: WayFloTokens.fontFamily,
        fontSize: WayFloTypography.bodySize,
        height: 22 / 16,
        fontWeight: WayFloTypography.semibold,
      );
  const WfDashTextStyle.caption({super.color})
    : super(
        fontFamily: WayFloTokens.fontFamily,
        fontSize: WayFloTypography.footnoteSize,
        height: 18 / 13,
        fontWeight: WayFloTypography.medium,
      );
  const WfDashTextStyle.input({super.color})
    : super(
        fontFamily: WayFloTokens.fontFamily,
        fontSize: WayFloTypography.bodySize,
        height: 22 / 16,
        fontWeight: WayFloTypography.regular,
      );
  const WfDashTextStyle.cardTitle({super.color})
    : super(
        fontFamily: WayFloTokens.fontFamily,
        fontSize: WayFloTypography.headlineSize,
        height: 22 / 17,
        fontWeight: WayFloTypography.semibold,
      );
  const WfDashTextStyle.pageTitle({super.color})
    : super(
        fontFamily: WayFloTokens.fontFamily,
        fontSize: WayFloTypography.title1Size,
        height: 34 / 28,
        fontWeight: WayFloTypography.bold,
      );
  const WfDashTextStyle.metricSmall({super.color})
    : super(
        fontFamily: WayFloTokens.fontFamily,
        fontSize: WayFloTypography.title1Size,
        height: 34 / 28,
        fontWeight: WayFloTypography.bold,
      );
  const WfDashTextStyle.metric({super.color})
    : super(
        fontFamily: WayFloTokens.fontFamily,
        fontSize: WayFloTypography.largeTitleSize,
        height: 41 / 34,
        fontWeight: WayFloTypography.bold,
      );
}
