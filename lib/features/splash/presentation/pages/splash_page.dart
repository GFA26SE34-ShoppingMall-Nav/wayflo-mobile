import 'dart:async';
import 'package:wayflo_mobile/core/widgets/sky_glass.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/features/authentication/data/session_restore_diagnostics.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/login_page.dart';
import 'package:wayflo_mobile/features/home/presentation/pages/home_page.dart';
import 'package:wayflo_mobile/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_home_page.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  Timer? _splashTimer;
  bool _hasNavigated = false;
  bool _isRestoring = false;
  bool _restoreFailed = false;
  String _restoreFailureMessage = '';

  @override
  void initState() {
    super.initState();

    _splashTimer = Timer(const Duration(seconds: 5), _navigateToApp);
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    super.dispose();
  }

  Future<void> _navigateToApp() async {
    if (_hasNavigated || _isRestoring) return;
    setState(() {
      _isRestoring = true;
      _restoreFailed = false;
    });

    Widget destination;
    try {
      final user = await AppDependencies.sessionRestorer.restore();
      destination = user == null
          ? const OnboardingPage()
          : user.role == 'BUILDING_STAFF'
          ? const StaffHomePage()
          : const HomePage();
    } catch (error) {
      debugPrint(
        '[SessionRestore] ${SessionRestoreDiagnostics.metadata(error)}',
      );
      // A temporary failure is not proof that the saved session expired.
      if (mounted) {
        setState(() {
          _isRestoring = false;
          _restoreFailed = true;
          _restoreFailureMessage = SessionRestoreDiagnostics.describe(error);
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

  Future<void> _signInAgain() async {
    if (_isRestoring || _hasNavigated) return;
    setState(() => _isRestoring = true);
    try {
      await AppDependencies.tokenStorage.clear();
      if (!mounted) return;
      _hasNavigated = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const LoginPage()),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isRestoring = false;
        _restoreFailureMessage = 'Chưa xóa được phiên cũ. Vui lòng thử lại.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SkyPage(
      child: Column(
        children: [
          const SizedBox(height: 24),
          const SkyArt('mall', height: 270),
          const SizedBox(height: 16),
          const Icon(
            Icons.layers_rounded,
            color: WfColors.actionPrimary,
            size: 64,
          ),
          const SizedBox(height: 16),
          const SkyWordmark(size: 48),
          const SizedBox(height: 12),
          const Text(
            'Bản đồ trong nhà 3D',
            style: WfType.sectionTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 48),
          if (!_restoreFailed)
            const SizedBox(
              width: 30,
              height: 30,
              child: CircularProgressIndicator(
                color: WfColors.actionPrimary,
                strokeWidth: 3,
              ),
            ),
          const SizedBox(height: 16),
          Text(
            _restoreFailed ? 'Chưa thể mở WayFlo' : 'Đang mở WayFlo…',
            style: WfType.bodySmall,
          ),
          if (_restoreFailed) ...[
            const SizedBox(height: 16),
            Text(
              _restoreFailureMessage,
              textAlign: TextAlign.center,
              style: WfType.bodySmall,
            ),
            const SizedBox(height: 20),
            SkyButton(
              'Thử lại',
              onPressed: _isRestoring ? null : _navigateToApp,
            ),
            const SizedBox(height: 12),
            SkyButton(
              'Đăng nhập lại',
              outlined: true,
              onPressed: _isRestoring ? null : _signInAgain,
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
