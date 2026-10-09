import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/authentication/data/session_restorer.dart';
import 'package:wayflo_mobile/features/home/presentation/pages/home_page.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/experience_setup_intro_page.dart';
import 'package:wayflo_mobile/core/constants/asset_constants.dart';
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
  bool _restoring = false;
  bool _restoreFailed = false;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    );

    _restoreSession();
  }

  Future<void> _restoreSession() async {
    if (_restoring || _hasNavigated) return;
    setState(() {
      _restoring = true;
      _restoreFailed = false;
    });
    try {
      final user = await SessionRestorer(
        AppDependencies.dioClient.dio,
        AppDependencies.tokenStorage,
      ).restore();
      Widget destination = const OnboardingPage();
      if (user != null) {
        var completed = await AppDependencies.onboardingStorage
            .isOnboardingCompleted(user.email);
        if (!completed) {
          final result = await AppDependencies.getUserPreferences();
          if (result case Success(:final data)) {
            completed = data.personalizationEnabled;
            if (completed) {
              await AppDependencies.onboardingStorage.setOnboardingCompleted(
                user.email,
              );
            }
          } else {
            throw StateError('Cannot restore onboarding state');
          }
        }
        destination = completed
            ? const HomePage()
            : ExperienceSetupIntroPage(
                fullName: user.fullName,
                email: user.email,
              );
      }
      if (!mounted) return;
      _hasNavigated = true;
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute<void>(builder: (_) => destination));
    } catch (_) {
      if (mounted) setState(() => _restoreFailed = true);
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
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
        systemNavigationBarColor: const Color(0xFF102B63),
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF23439A), Color(0xFF1C3C88), Color(0xFF102B63)],
              stops: [0, 0.55, 1],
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
                    AssetConstants.loadingAnimation,
                    controller: _animationController,
                    fit: BoxFit.contain,
                    repeat: false,
                    onLoaded: (composition) {
                      _animationController.duration = const Duration(
                        seconds: 5,
                      );
                      if (!_animationController.isAnimating &&
                          !_animationController.isCompleted) {
                        _animationController.forward(from: 0);
                      }
                    },
                  ),
                ),

                if (_restoreFailed) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      'Chưa thể khôi phục phiên. Kiểm tra kết nối và thử lại. '
                      'Phiên đã lưu vẫn được giữ trên máy.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                  TextButton(
                    onPressed: _restoring ? null : _restoreSession,
                    child: const Text(
                      'Thử lại',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ] else
                  const Text(
                    'Đang khôi phục phiên đăng nhập…',
                    style: TextStyle(color: Colors.white),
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
        child: Image.asset(AssetConstants.wayFloLogo, fit: BoxFit.contain),
      ),
    );
  }
}
