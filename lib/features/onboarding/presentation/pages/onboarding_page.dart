import 'package:wayflo_mobile/core/widgets/dash_entry.dart';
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
      art: 'mall-crystal-portrait.png',
      title: 'Khám phá từng tầng',
      description: 'Dễ dàng tìm cửa hàng và tiện ích trong tòa nhà.',
    ),
    (
      art: 'mall-navigation-portrait.png',
      title: 'Tìm đường dễ dàng',
      description: 'Từng bước rõ ràng, đến đúng nơi bạn cần.',
    ),
    (
      art: 'mall-heart-portrait.png',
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
    footer: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DashEntryButton('Đăng ký ngay', onPressed: _openRegisterPage),
        const SizedBox(height: 12),
        DashEntryButton('Đăng nhập', outlined: true, onPressed: _openLoginPage),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Flexible(child: DashEntryBrand()),
            TextButton(onPressed: _openLoginPage, child: const Text('Bỏ qua')),
          ],
        ),
        const SizedBox(height: 36),
        const Text('KHÁM PHÁ WAYFLO', style: WfDashType.caption),
        const SizedBox(height: 12),
        SizedBox(
          height: _slideHeight(context),
          child: PageView.builder(
            controller: _pageController,
            itemCount: _slides.length,
            onPageChanged: (index) => setState(() => _currentPage = index),
            itemBuilder: (_, index) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_slides[index].title, style: WfDashType.pageTitle),
                const SizedBox(height: 12),
                Text(_slides[index].description, style: WfDashType.body),
              ],
            ),
          ),
        ),
        _buildPageIndicator(),
        SizedBox(height: MediaQuery.sizeOf(context).height < 700 ? 36 : 140),
      ],
    ),
  );

  double _slideHeight(BuildContext context) {
    final width = (MediaQuery.sizeOf(context).width - 32).clamp(0.0, 480.0);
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
              measure(slide.title, WfDashType.pageTitle) +
              12 +
              measure(slide.description, WfDashType.body) +
              24,
        )
        .reduce((a, b) => a > b ? a : b);
  }

  Widget _buildPageIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: List.generate(_slides.length, (index) {
        final isSelected = index == _currentPage;

        return AnimatedContainer(
          duration: WfDashMotion.duration(
            WfDashMotion.normal,
            reduceMotion: MediaQuery.disableAnimationsOf(context),
          ),
          width: isSelected ? 28 : 7,
          height: 7,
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
