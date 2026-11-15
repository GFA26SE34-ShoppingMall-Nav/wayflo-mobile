import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/continuous_page_background.dart';
import 'package:wayflo_mobile/core/location/native_map_rendering.dart';
import 'package:wayflo_mobile/core/widgets/dismiss_keyboard_on_tap_outside.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/features/splash/presentation/pages/splash_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  configureNativeMapRendering();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,

      theme: AppTheme.light,

      builder: (context, child) {
        return ContinuousPageBackground(
          child: DismissKeyboardOnTapOutside(
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },

      home: const SplashPage(),
    );
  }
}
