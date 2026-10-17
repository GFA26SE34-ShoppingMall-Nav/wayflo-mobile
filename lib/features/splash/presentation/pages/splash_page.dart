import 'dart:async';
import 'package:wayflo_mobile/core/widgets/dash_entry.dart';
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
  Widget build(BuildContext context) => DashEntryPage(
    background: 'app-soft-blue-portrait.png',
    child: SizedBox(
      height:
          (MediaQuery.sizeOf(context).height -
                  MediaQuery.paddingOf(context).vertical -
                  32)
              .clamp(560, 1000),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const DashEntryBrand(size: 48),
          const SizedBox(height: 12),
          const Text(
            'Mọi điểm đến, trong tầm tay.',
            style: WfDashType.body,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 48),
          if (!_restoreFailed)
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: WfDashColors.primary,
              ),
            ),
          const SizedBox(height: 16),
          Text(
            _restoreFailed ? 'Chưa thể mở WayFlo' : 'Đang mở WayFlo…',
            style: WfDashType.caption,
          ),
          if (_restoreFailed) ...[
            const SizedBox(height: 16),
            Text(
              _restoreFailureMessage,
              textAlign: TextAlign.center,
              style: WfDashType.body,
            ),
            const SizedBox(height: 24),
            DashEntryButton(
              'Thử lại',
              onPressed: _isRestoring ? null : _navigateToApp,
            ),
            const SizedBox(height: 12),
            DashEntryButton(
              'Đăng nhập lại',
              outlined: true,
              onPressed: _isRestoring ? null : _signInAgain,
            ),
          ],
        ],
      ),
    ),
  );
}
