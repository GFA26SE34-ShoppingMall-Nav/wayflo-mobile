import 'package:flutter/material.dart';
import 'wayflo_dash_tokens.dart';

/// Const text styles backed by the approved roles. No per-screen size/weight/line-height overrides.
class WfDashTextStyle extends TextStyle {
  const WfDashTextStyle.body({super.color})
    : super(
        fontFamily: WfDashTypography.fontFamily,
        fontSize: 14,
        height: 22 / 14,
        fontWeight: FontWeight.w400,
        letterSpacing: WfDashTypography.letterSpacing,
      );
  const WfDashTextStyle.button({super.color})
    : super(
        fontFamily: WfDashTypography.fontFamily,
        fontSize: 14,
        height: 22 / 14,
        fontWeight: FontWeight.w500,
        letterSpacing: WfDashTypography.letterSpacing,
      );
  const WfDashTextStyle.caption({super.color})
    : super(
        fontFamily: WfDashTypography.fontFamily,
        fontSize: 12,
        height: 18 / 12,
        fontWeight: FontWeight.w400,
        letterSpacing: WfDashTypography.letterSpacing,
      );
  const WfDashTextStyle.input({super.color})
    : super(
        fontFamily: WfDashTypography.fontFamily,
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w400,
        letterSpacing: WfDashTypography.letterSpacing,
      );
  const WfDashTextStyle.cardTitle({super.color})
    : super(
        fontFamily: WfDashTypography.fontFamily,
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w600,
        letterSpacing: WfDashTypography.letterSpacing,
      );
  const WfDashTextStyle.pageTitle({super.color})
    : super(
        fontFamily: WfDashTypography.fontFamily,
        fontSize: 24,
        height: 32 / 24,
        fontWeight: FontWeight.w600,
        letterSpacing: WfDashTypography.letterSpacing,
      );
  const WfDashTextStyle.metricSmall({super.color})
    : super(
        fontFamily: WfDashTypography.fontFamily,
        fontSize: 28,
        fontFeatures: const [FontFeature.tabularFigures()],
        height: 36 / 28,
        fontWeight: FontWeight.w600,
        letterSpacing: WfDashTypography.letterSpacing,
      );
  const WfDashTextStyle.metric({super.color})
    : super(
        fontFamily: WfDashTypography.fontFamily,
        fontSize: 36,
        fontFeatures: const [FontFeature.tabularFigures()],
        height: 44 / 36,
        fontWeight: FontWeight.w600,
        letterSpacing: WfDashTypography.letterSpacing,
      );
}
