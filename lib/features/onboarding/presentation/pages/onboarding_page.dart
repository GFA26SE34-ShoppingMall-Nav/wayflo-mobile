import 'package:wayflo_mobile/core/widgets/sky_glass.dart';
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

  final List<String> _images = ['mall', 'location', 'facade'];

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

      final nextPage = (_currentPage + 1) % _images.length;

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
  Widget build(BuildContext context) {
    return SkyPage(
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SkyButton('Đăng ký ngay', onPressed: _openRegisterPage),
          const SizedBox(height: 12),
          SkyButton('Đăng nhập', outlined: true, onPressed: _openLoginPage),
        ],
      ),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _openLoginPage,
              child: const Text('Bỏ qua'),
            ),
          ),
          SizedBox(
            height: MediaQuery.sizeOf(context).height < 700 ? 270 : 350,
            child: PageView.builder(
              controller: _pageController,
              itemCount: _images.length,
              onPageChanged: (index) => setState(() => _currentPage = index),
              itemBuilder: (_, index) => SkyArt(_images[index], height: 350),
            ),
          ),
          const SizedBox(height: 12),
          _buildPageIndicator(),
          const SizedBox(height: 28),
          const SkyWordmark(size: 34),
          const SizedBox(height: 20),
          const SkyHeading(
            'WayFlo xin chào!',
            'Khám phá bản đồ 3D và tìm đường trong nhà.',
            center: true,
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildPageIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_images.length, (index) {
        final isSelected = index == _currentPage;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: isSelected ? 28 : 7,
          height: 7,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: isSelected ? WfColors.actionPrimary : WfColors.borderDefault,
            borderRadius: BorderRadius.circular(10),
          ),
        );
      }),
    );
  }
}
