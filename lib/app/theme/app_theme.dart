import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';

/// Apple-inspired semantic baseline used by Visitor and Navigator overlays.
abstract final class AppTheme {
  static ThemeData get light => DashVisitorTheme.themeData(
    ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: WayFloTokens.fontFamily,
    ),
  );

  /// Dark-ready theme for tests and progressive screen migration.
  /// Do not enable ThemeMode.system until all Visitor screens are audited.
  static ThemeData get dark => DashVisitorTheme.themeData(
    ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: WayFloTokens.fontFamily,
    ),
  );
}
