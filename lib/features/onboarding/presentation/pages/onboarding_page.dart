import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/login_page.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/register_page.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() =>
      _OnboardingPageState();
}

class _OnboardingPageState
    extends State<OnboardingPage> {
  final PageController _pageController =
  PageController();

  final List<String> _images = [
    'assets/images/onboarding_1.png',
    'assets/images/onboarding_2.jpg',
    'assets/images/onboarding_3.jpg',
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

    _autoSlideTimer = Timer.periodic(
      const Duration(seconds: 3),
          (timer) {
        if (!mounted ||
            !_pageController.hasClients) {
          return;
        }

        final nextPage =
            (_currentPage + 1) % _images.length;

        _pageController.animateToPage(
          nextPage,
          duration:
          const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      },
    );
  }

  void _openLoginPage() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => const LoginPage(),
      ),
    );
  }

  void _openRegisterPage() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => const RegisterPage(),
      ),
    );
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _pageController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFCFCFD),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            24,
            18,
            24,
            20,
          ),
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: _openLoginPage,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    foregroundColor:
                    const Color(0xFF8D96A8),
                  ),
                  child: const Text(
                    'Bỏ qua',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              const Text(
                'BẮT ĐẦU NÀO',
                style: TextStyle(
                  color: Color(0xFFA4ACBA),
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),

              const SizedBox(height: 8),

              RichText(
                text: const TextSpan(
                  style: TextStyle(
                    fontSize: 32,
                    height: 1.1,
                    fontWeight: FontWeight.w900,
                  ),
                  children: [
                    TextSpan(
                      text: 'WAYFLO ',
                      style: TextStyle(
                        color: Color(0xFF0A1628),
                      ),
                    ),
                    TextSpan(
                      text: 'XIN CHÀO!',
                      style: TextStyle(
                        color: Color(0xFF1559DF),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              const Text(
                'Khám phá và điều hướng bản đồ 2D và bản đồ 3D '
                    'trong nhà thông minh, nhanh chóng và chuẩn xác.',
                style: TextStyle(
                  color: Color(0xFF7A8395),
                  fontSize: 15,
                  height: 1.6,
                ),
              ),

              const SizedBox(height: 24),

              Expanded(
                child: Column(
                  children: [
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius:
                          BorderRadius.circular(28),
                          border: Border.all(
                            color:
                            const Color(0xFFEDF0F5),
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color:
                              Color(0x10000000),
                              blurRadius: 20,
                              offset: Offset(0, 8),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius:
                          BorderRadius.circular(28),
                          child: PageView.builder(
                            controller:
                            _pageController,
                            itemCount: _images.length,
                            onPageChanged: (index) {
                              setState(() {
                                _currentPage = index;
                              });
                            },
                            itemBuilder:
                                (context, index) {
                              return Padding(
                                padding:
                                const EdgeInsets.all(
                                  12,
                                ),
                                child: Image.asset(
                                  _images[index],
                                  fit: BoxFit.contain,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    _buildPageIndicator(),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              const Text(
                'Bạn là người mới?',
                style: TextStyle(
                  color: Color(0xFF687286),
                  fontSize: 14,
                ),
              ),

              const SizedBox(height: 10),

              SizedBox(
                width: double.infinity,
                height: 58,
                child: ElevatedButton(
                  onPressed: _openRegisterPage,
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                    const Color(0xFF245DE0),
                    foregroundColor: Colors.white,
                    elevation: 7,
                    shadowColor:
                    const Color(0x55245DE0),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                      BorderRadius.circular(17),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment:
                    MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Đăng ký ngay!',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(width: 12),
                      Icon(
                        Icons.arrow_forward_rounded,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              Row(
                mainAxisAlignment:
                MainAxisAlignment.center,
                children: [
                  const Text(
                    'Bạn đã có tài khoản? ',
                    style: TextStyle(
                      color: Color(0xFF737D90),
                      fontSize: 14,
                    ),
                  ),
                  GestureDetector(
                    onTap: _openLoginPage,
                    child: const Text(
                      'Đăng nhập',
                      style: TextStyle(
                        color: Color(0xFF1559DF),
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPageIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        _images.length,
            (index) {
          final isSelected =
              index == _currentPage;

          return AnimatedContainer(
            duration:
            const Duration(milliseconds: 250),
            width: isSelected ? 28 : 7,
            height: 7,
            margin: const EdgeInsets.symmetric(
              horizontal: 4,
            ),
            decoration: BoxDecoration(
              color: isSelected
                  ? const Color(0xFF245DE0)
                  : const Color(0xFFE6E9EF),
              borderRadius:
              BorderRadius.circular(10),
            ),
          );
        },
      ),
    );
  }
}