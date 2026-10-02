import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'package:wayflo_mobile/features/onboarding/presentation/pages/onboarding_page.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;

  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    );

    _animationController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _openLoginPage();
      }
    });
  }

  void _openLoginPage() {
    if (!mounted || _hasNavigated) {
      return;
    }

    _hasNavigated = true;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (context) => const OnboardingPage(),
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor:
        const Color(0xFF102B63),
        systemNavigationBarIconBrightness:
        Brightness.light,
      ),
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF23439A),
                Color(0xFF1C3C88),
                Color(0xFF102B63),
              ],
              stops: [
                0,
                0.55,
                1,
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 4),

                const _WayfloLogo(),

                const SizedBox(height: 28),

                const Text(
                  'WayFlo',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 42,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.5,
                  ),
                ),

                const SizedBox(height: 16),

                const Text(
                  'Bản đồ trong nhà 3D',
                  style: TextStyle(
                    color: Color(0xFFB9C8EA),
                    fontSize: 17,
                    fontWeight: FontWeight.w400,
                  ),
                ),

                const Spacer(flex: 4),

                SizedBox(
                  width: 280,
                  height: 160,
                  child: Lottie.asset(
                    'assets/animations/loading.json',
                    controller: _animationController,
                    fit: BoxFit.contain,
                    repeat: false,
                    onLoaded: (composition) {
                      if (!_animationController.isAnimating &&
                          !_animationController.isCompleted) {
                        _animationController.forward(from: 0);
                      }
                    },
                  ),
                ),

                const SizedBox(height: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WayfloLogo extends StatelessWidget {
  const _WayfloLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 132,
      height: 132,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(34),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55004BB4),
            blurRadius: 32,
            spreadRadius: 4,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Image.asset(
          'assets/images/wayflo_logo.jpg',
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}