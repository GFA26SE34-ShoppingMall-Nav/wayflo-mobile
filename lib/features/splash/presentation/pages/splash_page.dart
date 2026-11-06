import 'package:wayflo_mobile/features/onboarding/presentation/widgets/approved_entry_background.dart';
import 'dart:async';
import 'package:wayflo_mobile/core/widgets/dash_entry.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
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
              'assets/backgrounds/entry/approved-navigation-mark.png',
              width: 88,
              height: 88,
              fit: BoxFit.cover,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'WayFlo',
          style: WayFloTypography.title1.copyWith(
            fontSize: WayFloTypography.largeTitleSize,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Mọi điểm đến, trong tầm tay.',
          style: WayFloTypography.body.copyWith(
            fontSize: WayFloTypography.subheadlineSize,
            color: WfDashColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 48),
        AnimatedSwitcher(
          duration: WfDashMotion.duration(
            WfDashMotion.normal,
            reduceMotion: MediaQuery.disableAnimationsOf(context),
          ),
          child: _restoreFailed
              ? Container(
                  key: const ValueKey('splash-error'),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: WfDashColors.tint50,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.wifi_off_rounded,
                        color: WfDashColors.textSecondary,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Chưa thể mở WayFlo',
                        style: WayFloTypography.headline,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _restoreFailureMessage,
                        style: WayFloTypography.body,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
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
                  ),
                )
              : Column(
                  key: const ValueKey('splash-loading'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CupertinoActivityIndicator(
                      radius: 11,
                      color: WayFloTokens.brandBlue,
                      animating: !MediaQuery.disableAnimationsOf(context),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Đang khởi động…',
                      style: WayFloTypography.caption.copyWith(
                        fontSize: WayFloTypography.footnoteSize,
                      ),
                    ),
                  ],
                ),
        ),
      ],
    ),
  );
}
