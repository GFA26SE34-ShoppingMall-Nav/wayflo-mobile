import 'package:wayflo_mobile/core/widgets/approved_entry_background.dart';
import 'package:wayflo_mobile/core/widgets/dash_entry.dart';
import 'package:wayflo_mobile/features/authentication/presentation/widgets/sky_auth_ui.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/login_page.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/register_page.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();

  static const _slides = [
    (
      art: 'approved-mall-discover.png',
      title: 'Khám phá từng tầng',
      description: 'Dễ dàng tìm cửa hàng và tiện ích trong tòa nhà.',
    ),
    (
      art: 'approved-mall-route.png',
      title: 'Tìm đường dễ dàng',
      description: 'Từng bước rõ ràng, đến đúng nơi bạn cần.',
    ),
    (
      art: 'approved-mall-saved.png',
      title: 'Thêm điểm đến, thêm niềm vui',
      description: 'Lưu nơi yêu thích, khám phá thêm điều thú vị.',
    ),
  ];

  int _currentPage = 0;
  Timer? _autoSlideTimer;

  @override
  void initState() {
    super.initState();
    _startAutoSlide();
  }

  void _startAutoSlide() {
    _autoSlideTimer?.cancel();

    _autoSlideTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!mounted ||
          !_pageController.hasClients ||
          MediaQuery.disableAnimationsOf(context)) {
        return;
      }

      final nextPage = (_currentPage + 1) % _slides.length;

      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  void _openLoginPage() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (context) => const LoginPage()));
  }

  void _openRegisterPage() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (context) => const RegisterPage()));
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _pageController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DashEntryPage(
    background: _slides[_currentPage].art,
    backgroundLayer: const ApprovedEntryBackground(),
    footer: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _action('Đăng ký', _openRegisterPage),
        const SizedBox(height: 12),
        _action('Đăng nhập', _openLoginPage, secondary: true),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.asset(
                'assets/backgrounds/entry/approved-navigation-mark.png',
                width: 24,
                height: 24,
                excludeFromSemantics: true,
              ),
            ),
            const SizedBox(width: 8),
            const Expanded(child: DashEntryBrand(size: 22)),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: (MediaQuery.sizeOf(context).height * .43).clamp(190.0, 380.0),
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (r) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                WayFloTokens.bgPrimary,
                WayFloTokens.bgPrimary,
                WayFloTokens.transparent,
              ],
              stops: [0, .88, 1],
            ).createShader(r),
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (r) => const LinearGradient(
                colors: [
                  WayFloTokens.transparent,
                  WayFloTokens.bgPrimary,
                  WayFloTokens.bgPrimary,
                  WayFloTokens.transparent,
                ],
                stops: [0, .035, .965, 1],
              ).createShader(r),
              child: _buildHero(),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: _slideHeight(context),
          child: PageView.builder(
            controller: _pageController,
            itemCount: _slides.length,
            onPageChanged: (index) => setState(() => _currentPage = index),
            itemBuilder: (_, index) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _slides[index].title,
                  textAlign: TextAlign.center,
                  style: WayFloTypography.title1,
                ),
                const SizedBox(height: 12),
                Text(
                  _slides[index].description,
                  textAlign: TextAlign.center,
                  style: WayFloTypography.body.copyWith(
                    color: WfDashColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        _buildPageIndicator(),
        const SizedBox(height: 12),
      ],
    ),
  );

  Widget _action(String text, VoidCallback onTap, {bool secondary = false}) =>
      SkyAuthButton(text, outlined: secondary, onPressed: onTap);

  Widget _buildHero() => LayoutBuilder(
    builder: (context, bounds) => GestureDetector(
      onHorizontalDragStart: (_) => _autoSlideTimer?.cancel(),
      onHorizontalDragUpdate: (details) {
        if (!_pageController.hasClients) return;
        final position = _pageController.position;
        _pageController.jumpTo(
          (position.pixels -
                  details.delta.dx *
                      position.viewportDimension /
                      bounds.maxWidth)
              .clamp(position.minScrollExtent, position.maxScrollExtent),
        );
      },
      onHorizontalDragEnd: (details) {
        if (!_pageController.hasClients) return;
        final page = _pageController.page ?? 0;
        final velocity = details.primaryVelocity ?? 0;
        final target =
            (velocity.abs() > 300
                    ? (velocity < 0 ? page.floor() + 1 : page.ceil() - 1)
                    : page.round())
                .clamp(0, _slides.length - 1);
        _pageController.animateToPage(
          target,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
        _startAutoSlide();
      },
      onHorizontalDragCancel: _startAutoSlide,
      child: AnimatedBuilder(
        animation: _pageController,
        builder: (context, _) {
          final page = _pageController.hasClients
              ? (_pageController.page ?? 0.0)
              : 0.0;
          return Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              for (var index = 0; index < _slides.length; index++)
                Positioned(
                  left: (index - page) * bounds.maxWidth,
                  top: 0,
                  width: bounds.maxWidth,
                  height: bounds.maxHeight,
                  child: Image.asset(
                    'assets/backgrounds/entry/${_slides[index].art}',
                    key: index == _currentPage
                        ? const ValueKey('entry-background-image')
                        : null,
                    fit: BoxFit.cover,
                    alignment: Alignment.bottomCenter,
                    errorBuilder: (_, _, _) =>
                        const ColoredBox(color: WfDashColors.tint50),
                    cacheWidth:
                        (bounds.maxWidth *
                                MediaQuery.devicePixelRatioOf(context))
                            .round()
                            .clamp(360, 1080),
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );

  double _slideHeight(BuildContext context) {
    final width = (MediaQuery.sizeOf(context).width - 48).clamp(0.0, 480.0);
    double measure(String text, TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: style.copyWith(
            fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
          ),
        ),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout(maxWidth: width);
      final height = painter.height;
      painter.dispose();
      return height;
    }

    return _slides
        .map(
          (slide) =>
              measure(slide.title, WayFloTypography.title1) +
              12 +
              measure(slide.description, WayFloTypography.body) +
              24,
        )
        .reduce((a, b) => a > b ? a : b);
  }

  Widget _buildPageIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_slides.length, (index) {
        final isSelected = index == _currentPage;

        return AnimatedContainer(
          duration: WfDashMotion.duration(
            WfDashMotion.normal,
            reduceMotion: MediaQuery.disableAnimationsOf(context),
          ),
          width: isSelected ? 22 : 6,
          height: 6,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: isSelected ? WfDashColors.primary : WfDashColors.cardBorder,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}
