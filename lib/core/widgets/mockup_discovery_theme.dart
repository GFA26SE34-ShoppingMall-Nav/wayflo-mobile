import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/entry_mockup_theme.dart';
import 'dash_visitor_ui.dart';

/// Opt in only screens with reviewed mockups; Staff and unreviewed routes stay unchanged.
class MockupDiscoveryTheme extends StatelessWidget {
  const MockupDiscoveryTheme({super.key, required this.child, this.background});
  final Widget child;
  final String? background;
  @override
  Widget build(BuildContext context) => Theme(
    data: EntryMockupTheme.apply(DashVisitorTheme.themeData(Theme.of(context))),
    child: DashVisitorScope(background: background, child: child),
  );
}
