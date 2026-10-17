import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';

/// One dashboard baseline for both roles, including Navigator-owned overlays.
abstract final class AppTheme {
  static ThemeData get light => DashVisitorTheme.themeData(
    ThemeData(useMaterial3: true, fontFamily: WfDashTypography.fontFamily),
  );
}
