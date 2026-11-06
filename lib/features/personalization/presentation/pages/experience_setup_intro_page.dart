import '../widgets/dash_setup_ui.dart' show DashSetupButton;
import '../widgets/mall_setup_background.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/dash_entry.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/home/presentation/pages/home_page.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/visitor_profile_draft.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/user_type_page.dart';

class ExperienceSetupIntroPage extends StatefulWidget {
  const ExperienceSetupIntroPage({
    super.key,
    required this.fullName,
    required this.email,
    this.clock,
  });

  final String fullName;
  final String email;
  final DateTime Function()? clock;

  @override
  State<ExperienceSetupIntroPage> createState() =>
      _ExperienceSetupIntroPageState();
}

class _ExperienceSetupIntroPageState extends State<ExperienceSetupIntroPage> {
  bool _skipping = false;

  String get _greeting => experienceSetupGreeting(
    widget.clock?.call() ?? DateTime.now(),
    widget.fullName,
  );

  void _start(BuildContext context) {
    final draft = VisitorProfileDraft(
      fullName: widget.fullName,
      email: widget.email,
    );
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => UserTypePage(draft: draft)));
  }

  Future<void> _skip() async {
    if (_skipping) return;
    setState(() => _skipping = true);
    try {
      // Skipping is local onboarding state, not consent to personalized data.
      await AppDependencies.onboardingStorage.setOnboardingCompleted(
        widget.email,
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const HomePage()),
        (_) => false,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _skipping = false);
      AppTopNotification.showError(
        context,
        'Chưa thể bỏ qua thiết lập. Vui lòng thử lại.',
      );
    }
  }

  @override
  Widget build(BuildContext context) => DashEntryPage(
    backgroundLayer: const MallSetupBackground(),
    footer: Row(
      children: [
        Expanded(
          flex: 2,
          child: DashSetupButton(
            'Để sau',
            outlined: true,
            loading: _skipping,
            onPressed: _skipping ? null : _skip,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: DashSetupButton(
            'Khám phá ngay',
            onPressed: _skipping ? null : () => _start(context),
          ),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DashEntryBrand(size: 24),
        SizedBox(
          height: (MediaQuery.sizeOf(context).height * .09).clamp(28.0, 72.0),
        ),
        Text(
          _greeting,
          style: WayFloTypography.body.copyWith(
            color: WfDashColors.primary,
            fontSize: WayFloTypography.title3Size,
            fontWeight: WayFloTypography.semibold,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Điểm đến nào\ndành cho bạn?',
          style: WayFloTypography.title1.copyWith(
            fontSize: WayFloTypography.displaySmallSize,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Vài lựa chọn. Thêm bất ngờ.',
          style: WayFloTypography.body.copyWith(
            color: WfDashColors.textSecondary,
          ),
        ),
        const SizedBox(height: 20),
        _MallDiscoveryHero(
          height: (MediaQuery.sizeOf(context).height * .38).clamp(190.0, 330.0),
        ),
        const SizedBox(height: 8),
      ],
    ),
  );
}

String experienceSetupGreeting(DateTime now, String fullName) {
  final normalizedName = fullName.trim().replaceAll(RegExp(r'\s+'), ' ');
  final addressee = normalizedName.isEmpty ? 'bạn' : normalizedName;
  final period = switch (now.hour) {
    >= 5 && < 11 => 'buổi sáng',
    >= 11 && < 14 => 'buổi trưa',
    >= 14 && < 18 => 'buổi chiều',
    _ => 'buổi tối',
  };
  return 'Chào $period, $addressee!';
}

class _MallDiscoveryHero extends StatelessWidget {
  const _MallDiscoveryHero({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'Bản đồ trung tâm thương mại với tuyến đường đến điểm mua sắm',
    child: SizedBox(
      height: height,
      child: MallArtworkFade(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/backgrounds/entry/location-mall-diorama.png',
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
              cacheWidth: 1080,
            ),
            const CustomPaint(painter: _DiscoveryRoutePainter()),
          ],
        ),
      ),
    ),
  );
}

class _DiscoveryRoutePainter extends CustomPainter {
  const _DiscoveryRoutePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final route = Path()
      ..moveTo(size.width * .19, size.height * .82)
      ..cubicTo(
        size.width * .22,
        size.height * .70,
        size.width * .46,
        size.height * .76,
        size.width * .49,
        size.height * .64,
      )
      ..cubicTo(
        size.width * .52,
        size.height * .54,
        size.width * .64,
        size.height * .62,
        size.width * .68,
        size.height * .55,
      );

    canvas.drawPath(
      route,
      Paint()
        ..color = WayFloTokens.accentOverlay
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawPath(
      route,
      Paint()
        ..shader = const LinearGradient(
          colors: [WayFloTokens.brandBlue, WayFloTokens.cyan],
        ).createShader(Offset.zero & size)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );

    final start = Offset(size.width * .19, size.height * .82);
    canvas
      ..drawCircle(start, 12, Paint()..color = WayFloTokens.glassHighlight)
      ..drawCircle(start, 7, Paint()..color = WayFloTokens.brandBlue)
      ..drawCircle(start, 3, Paint()..color = WayFloTokens.bgPrimary);
  }

  @override
  bool shouldRepaint(covariant _DiscoveryRoutePainter oldDelegate) => false;
}
