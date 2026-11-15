import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/features/visitor/presentation/wayflo_component_preview_page.dart';

void main() => runApp(const WayFloComponentPreviewApp());

class WayFloComponentPreviewApp extends StatelessWidget {
  const WayFloComponentPreviewApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: ThemeMode.light,
    home: const WayFloComponentPreviewPage(),
  );
}
