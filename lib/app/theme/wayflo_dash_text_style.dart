import 'package:flutter/material.dart';
import 'wayflo_dash_tokens.dart';

/// Const text styles backed by the approved roles. No per-screen size/weight/line-height overrides.
class WfDashTextStyle extends TextStyle {
  const WfDashTextStyle.body({super.color})
    : super(
        fontFamily: WfDashTypography.fontFamily,
        fontSize: WayFloTypography.compactBodySize,
        height: 22 / 14,
        fontWeight: WayFloTypography.regular,
        letterSpacing: WfDashTypography.letterSpacing,
      );
  const WfDashTextStyle.button({super.color})
    : super(
        fontFamily: WfDashTypography.fontFamily,
        fontSize: WayFloTypography.compactBodySize,
        height: 22 / 14,
        fontWeight: WayFloTypography.medium,
        letterSpacing: WfDashTypography.letterSpacing,
      );
  const WfDashTextStyle.caption({super.color})
    : super(
        fontFamily: WfDashTypography.fontFamily,
        fontSize: WayFloTypography.captionSize,
        height: 18 / 12,
        fontWeight: WayFloTypography.regular,
        letterSpacing: WfDashTypography.letterSpacing,
      );
  const WfDashTextStyle.input({super.color})
    : super(
        fontFamily: WfDashTypography.fontFamily,
        fontSize: WayFloTypography.calloutSize,
        height: 24 / 16,
        fontWeight: WayFloTypography.regular,
        letterSpacing: WfDashTypography.letterSpacing,
      );
  const WfDashTextStyle.cardTitle({super.color})
    : super(
        fontFamily: WfDashTypography.fontFamily,
        fontSize: WayFloTypography.calloutSize,
        height: 24 / 16,
        fontWeight: WayFloTypography.semibold,
        letterSpacing: WfDashTypography.letterSpacing,
      );
  const WfDashTextStyle.pageTitle({super.color})
    : super(
        fontFamily: WfDashTypography.fontFamily,
        fontSize: WayFloTypography.sectionTitleSize,
        height: 32 / 24,
        fontWeight: WayFloTypography.semibold,
        letterSpacing: WfDashTypography.letterSpacing,
      );
  const WfDashTextStyle.metricSmall({super.color})
    : super(
        fontFamily: WfDashTypography.fontFamily,
        fontSize: WayFloTypography.title1Size,
        fontFeatures: const [FontFeature.tabularFigures()],
        height: 36 / 28,
        fontWeight: WayFloTypography.semibold,
        letterSpacing: WfDashTypography.letterSpacing,
      );
  const WfDashTextStyle.metric({super.color})
    : super(
        fontFamily: WfDashTypography.fontFamily,
        fontSize: WayFloTypography.displayLargeSize,
        fontFeatures: const [FontFeature.tabularFigures()],
        height: 44 / 36,
        fontWeight: WayFloTypography.semibold,
        letterSpacing: WfDashTypography.letterSpacing,
      );
}
