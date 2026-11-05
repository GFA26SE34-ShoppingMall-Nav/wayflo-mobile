import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wayflo_mobile/core/location/native_map_rendering.dart';
import 'package:wayflo_mobile/core/widgets/dismiss_keyboard_on_tap_outside.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/features/splash/presentation/pages/splash_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  configureNativeMapRendering();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  static const SystemUiOverlayStyle _defaultSystemUiStyle =
      SystemUiOverlayStyle(
        statusBarColor: WayFloTokens.transparent,
        statusBarIconBrightness: Brightness.dark,

        statusBarBrightness: Brightness.light,

        systemNavigationBarColor: AppColors.background,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarDividerColor: WayFloTokens.transparent,
      );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,

      theme: AppTheme.light,

      builder: (context, child) {
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: _defaultSystemUiStyle,
          child: DismissKeyboardOnTapOutside(
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },

      home: const SplashPage(),
    );
  }
}
