import 'package:wayflo_mobile/core/widgets/approved_entry_background.dart';
import 'dart:async';
import 'package:wayflo_mobile/core/widgets/dash_entry.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/features/authentication/data/session_restore_diagnostics.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/login_page.dart';
import 'package:wayflo_mobile/features/home/presentation/pages/home_page.dart';
import 'package:wayflo_mobile/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/experience_setup_intro_page.dart';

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
      final resetSurvey =
          user != null &&
          user.role == 'VISITOR' &&
          await AppDependencies.onboardingStorage.resetForDemoIfRequested(
            user.email,
          );
      destination = user == null ? const OnboardingPage() : const HomePage();
      if (resetSurvey) {
        destination = ExperienceSetupIntroPage(
          fullName: user.fullName,
          email: user.email,
        );
      }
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
    if (destination is HomePage || destination is ExperienceSetupIntroPage) {
      unawaited(AppDependencies.androidPush.start());
    }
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
    backgroundLayer: const ApprovedEntryBackground(),
    centerContent: true,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.asset(
              'assets/images/wayflo_mark.png',
              width: _restoreFailed ? 64 : 88,
              height: _restoreFailed ? 64 : 88,
              fit: BoxFit.contain,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'WayFlo',
          style: _restoreFailed
              ? WayFloTypography.title2
              : WayFloTypography.largeTitle,
        ),
        const SizedBox(height: 8),
        Text(
          'Mọi điểm đến, trong tầm tay.',
          style: WayFloTypography.subheadline.copyWith(
            color: WfDashColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
        SizedBox(height: _restoreFailed ? 40 : 48),
        AnimatedSwitcher(
          duration: WfDashMotion.duration(
            WfDashMotion.normal,
            reduceMotion: MediaQuery.disableAnimationsOf(context),
          ),
          child: _restoreFailed
              ? Padding(
                  key: const ValueKey('splash-error'),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 64,
                          height: 64,
                          decoration: const BoxDecoration(
                            color: WayFloTokens.accentOverlay,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.cloud_off_rounded,
                            color: WayFloTokens.brandBlue,
                            size: 28,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Semantics(
                        header: true,
                        liveRegion: true,
                        child: const Text(
                          'Chưa thể mở WayFlo',
                          style: WayFloTypography.title2,
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _restoreFailureMessage,
                        style: WayFloTypography.body.copyWith(
                          color: WayFloTokens.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 28),
                      DashEntryButton(
                        'Thử lại',
                        icon: const Icon(Icons.refresh_rounded, size: 20),
                        onPressed: _isRestoring ? null : _navigateToApp,
                      ),
                      const SizedBox(height: 12),
                      DashEntryButton(
                        'Đăng nhập lại',
                        outlined: true,
                        onPressed: _isRestoring ? null : _signInAgain,
                      ),
                    ],
                  ),
                )
              : const WayFloLoading(
                  key: ValueKey('splash-loading'),
                  label: 'Đang khởi động…',
                ),
        ),
      ],
    ),
  );
}
