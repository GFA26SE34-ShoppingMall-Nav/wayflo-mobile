import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter/material.dart';

/// Shared auth layout. Registration scrolls rather than shrinking its photo
/// or typography to squeeze a longer form into the sign-in viewport.
abstract final class AuthPageLayout {
  static const gutter = WfDashSpace.pageGutter;
  static const labelGap = 6.0;
  static const fieldGap = 8.0;
  static const groupGap = 12.0;

  static double heroHeight(MediaQueryData media) {
    final availableHeight =
        media.size.height - media.padding.vertical - media.viewInsets.bottom;
    return media.viewInsets.bottom > 0
        ? 32.0
        : (availableHeight - 640).clamp(32.0, 168.0);
  }
}
