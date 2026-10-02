import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wayflo_mobile/features/splash/presentation/pages/splash_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  static const SystemUiOverlayStyle _defaultSystemUiStyle =
  SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,

    statusBarBrightness: Brightness.light,

    systemNavigationBarColor: Color(0xFFF7F8FE),
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarDividerColor: Colors.transparent,
  );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor:
        const Color(0xFFF7F8FE),
      ),

      builder: (context, child) {
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: _defaultSystemUiStyle,
          child: child ?? const SizedBox.shrink(),
        );
      },

      home: const SplashPage(),
    );
  }
}