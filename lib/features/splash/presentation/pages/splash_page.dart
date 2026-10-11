import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/constants/asset_constants.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/login_page.dart';
import 'package:wayflo_mobile/features/home/presentation/pages/home_page.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_home_page.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;
  bool _hasNavigated = false;
  bool _isRestoring = false;
  bool _restoreFailed = false;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );

    _navigateToApp();
  }

  Future<void> _navigateToApp() async {
    if (_hasNavigated || _isRestoring) return;
    setState(() {
      _isRestoring = true;
      _restoreFailed = false;
    });

    // Minimum splash display time for brand experience.
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;

    Widget destination;
    try {
      final user = await AppDependencies.sessionRestorer.restore();
      destination = user == null
          ? const LoginPage()
          : user.role == 'BUILDING_STAFF'
          ? const StaffHomePage()
          : const HomePage();
    } catch (_) {
      // A temporary failure is not proof that the saved session expired.
      if (mounted) {
        setState(() {
          _isRestoring = false;
          _restoreFailed = true;
        });
      }
      return;
    }

    if (!mounted) return;
    _hasNavigated = true;
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute<void>(builder: (_) => destination));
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
                    errorBuilder: (context, error, stackTrace) => const Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    onLoaded: (composition) {
                      _animationController.duration = const Duration(
                        seconds: 3,
                      );
                      if (!_animationController.isAnimating &&
                          !_animationController.isCompleted) {
                        _animationController.forward(from: 0);
                      }
                    },
                  ),
                ),

                const Text(
                  'Đang mở WayFlo…',
                  style: TextStyle(color: Colors.white),
                ),
                if (_restoreFailed) ...[
                  const Padding(
                    padding: EdgeInsets.fromLTRB(24, 10, 24, 0),
                    child: Text(
                      'Chưa thể khôi phục phiên. Kiểm tra kết nối rồi thử lại.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                  TextButton(
                    onPressed: _isRestoring ? null : _navigateToApp,
                    child: const Text(
                      'Thử lại',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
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
          AssetConstants.wayFloLogo,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => const Icon(
            Icons.view_in_ar_rounded,
            size: 64,
            color: Color(0xFF075BDE),
          ),
        ),
      ),
    );
  }
}
