import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/login_page.dart';

class RegisterOtpPage extends StatefulWidget {
  final String fullName;
  final String email;
  final String password;

  const RegisterOtpPage({
    super.key,
    required this.fullName,
    required this.email,
    required this.password,
  });

  @override
  State<RegisterOtpPage> createState() =>
      _RegisterOtpPageState();
}

class _RegisterOtpPageState
    extends State<RegisterOtpPage> {
  final List<TextEditingController> _otpControllers =
  List.generate(
    6,
        (_) => TextEditingController(),
  );

  final List<FocusNode> _focusNodes = List.generate(
    6,
        (_) => FocusNode(),
  );

  Timer? _timer;

  int _remainingSeconds = 90;
  int _remainingAttempts = 3;

  bool _isVerifying = false;

  @override
  void initState() {
    super.initState();

    _startCountdown();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      _focusNodes.first.requestFocus();
    });
  }

  String get _otpCode {
    return _otpControllers
        .map((controller) => controller.text.trim())
        .join();
  }

  String get _formattedTime {
    final minutes = _remainingSeconds ~/ 60;
    final seconds = _remainingSeconds % 60;

    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  void _startCountdown() {
    _timer?.cancel();

    _remainingSeconds = 90;

    _timer = Timer.periodic(
      const Duration(seconds: 1),
          (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        if (_remainingSeconds <= 0) {
          timer.cancel();
          return;
        }

        setState(() {
          _remainingSeconds--;
        });
      },
    );
  }

  void _clearOtp() {
    for (final controller in _otpControllers) {
      controller.clear();
    }

    if (!mounted) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      _focusNodes.first.requestFocus();
    });
  }

  Future<void> _verifyOtp() async {
    if (_isVerifying || _remainingAttempts <= 0) {
      return;
    }

    setState(() {
      _isVerifying = true;
    });

    FocusManager.instance.primaryFocus?.unfocus();

    await Future<void>.delayed(
      const Duration(milliseconds: 100),
    );

    if (!mounted) return;

    final otpCode = _otpCode;

    if (otpCode.length < 6) {
      setState(() {
        _isVerifying = false;
      });

      await _showWarningDialog(
        message: 'Vui lòng nhập đầy đủ 6 số',
        description: 'Mã xác thực gồm 6 chữ số.',
      );

      return;
    }

    // OTP demo. Khi nối Backend sẽ gọi API xác thực.
    if (otpCode != '123456') {
      setState(() {
        if (_remainingAttempts > 0) {
          _remainingAttempts--;
        }

        _isVerifying = false;
      });

      await _showWarningDialog(
        message: 'Mã xác thực không chính xác!',
        description:
        'Bạn còn $_remainingAttempts lần nhập mã xác thực.',
      );

      return;
    }

    setState(() {
      _isVerifying = false;
    });

    if (!mounted) return;

    await _showSuccessDialog();
  }

  Future<void> _showWarningDialog({
    required String message,
    required String description,
  }) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: const Color(0x8C000000),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 28,
          ),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(
              maxWidth: 360,
            ),
            padding: const EdgeInsets.fromLTRB(
              24,
              22,
              24,
              20,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x30000000),
                  blurRadius: 28,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 92,
                  height: 92,
                  child: Lottie.asset(
                    'assets/animations/warning.json',
                    fit: BoxFit.contain,
                    repeat: true,
                  ),
                ),

                const SizedBox(height: 14),

                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFEA580C),
                    fontSize: 18,
                    height: 1.3,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 9),

                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF7B8497),
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 24),

                const Divider(
                  height: 1,
                  color: Color(0xFFEDF0F5),
                ),

                const SizedBox(height: 16),

                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                      _clearOtp();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                      const Color(0xFF075BDE),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'NHẬP LẠI',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showSuccessDialog() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: const Color(0x8C000000),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 28,
          ),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(
              maxWidth: 360,
            ),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 74,
                  height: 74,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE8F8EE),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    color: Color(0xFF16A34A),
                    size: 50,
                  ),
                ),

                const SizedBox(height: 18),

                const Text(
                  'Xác thực thành công!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF07172E),
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  'Tài khoản ${widget.email} đã được xác thực.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF7B8497),
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop();

                      Navigator.of(context)
                          .pushAndRemoveUntil(
                        MaterialPageRoute<void>(
                          builder: (context) =>
                          const LoginPage(),
                        ),
                            (route) => false,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                      const Color(0xFF075BDE),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'ĐẾN TRANG ĐĂNG NHẬP',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _resendOtp() {
    if (_remainingSeconds > 0) {
      return;
    }

    // Sau này gọi API gửi lại OTP ở đây.
    setState(() {
      _remainingAttempts = 3;
      _isVerifying = false;
    });

    _clearOtp();
    _startCountdown();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã yêu cầu gửi lại mã OTP'),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();

    for (final controller in _otpControllers) {
      controller.dispose();
    }

    for (final focusNode in _focusNodes) {
      focusNode.dispose();
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FE),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            20,
            22,
            20,
            24,
          ),
          keyboardDismissBehavior:
          ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              IconButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                padding: EdgeInsets.zero,
                alignment: Alignment.centerLeft,
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: Color(0xFF07172E),
                ),
              ),

              const SizedBox(height: 18),

              const Text(
                'XÁC THỰC TÀI KHOẢN',
                style: TextStyle(
                  color: Color(0xFF075BDE),
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                ),
              ),

              const SizedBox(height: 22),

              const Text(
                'Chúng tôi đã gửi mã xác thực (OTP) đến email.',
                style: TextStyle(
                  color: Color(0xFF626B7F),
                  fontSize: 14,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                widget.email,
                style: const TextStyle(
                  color: Color(0xFF075BDE),
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),

              const SizedBox(height: 12),

              const Text(
                'Vui lòng nhập mã xác thực để hoàn tất '
                    'quá trình đăng ký tài khoản.',
                style: TextStyle(
                  color: Color(0xFF8A93A5),
                  fontSize: 13,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 28),

              Row(
                mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
                children: List.generate(
                  6,
                      (index) => _buildOtpField(index),
                ),
              ),

              const SizedBox(height: 18),

              GestureDetector(
                onTap: _resendOtp,
                child: Text(
                  _remainingSeconds > 0
                      ? 'Gửi lại mã xác thực '
                      '($_formattedTime)'
                      : 'Gửi lại mã xác thực',
                  style: TextStyle(
                    color: _remainingSeconds > 0
                        ? const Color(0xFF6C91D5)
                        : const Color(0xFF075BDE),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),

              const SizedBox(height: 34),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed:
                  _remainingAttempts > 0 &&
                      !_isVerifying
                      ? _verifyOtp
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                    const Color(0xFF075BDE),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor:
                    const Color(0xFF9BB6E8),
                    disabledForegroundColor:
                    Colors.white70,
                    shape: RoundedRectangleBorder(
                      borderRadius:
                      BorderRadius.circular(10),
                    ),
                  ),
                  child: _isVerifying
                      ? const SizedBox(
                    width: 22,
                    height: 22,
                    child:
                    CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  )
                      : Text(
                    _remainingAttempts > 0
                        ? 'XÁC NHẬN'
                        : 'ĐÃ HẾT LƯỢT THỬ',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight:
                      FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOtpField(int index) {
    return SizedBox(
      width: 44,
      height: 54,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: (node, event) {
          final isBackspace =
              event is KeyDownEvent &&
                  event.logicalKey ==
                      LogicalKeyboardKey.backspace;

          if (isBackspace &&
              _otpControllers[index].text.isEmpty &&
              index > 0) {
            _otpControllers[index - 1].clear();
            _focusNodes[index - 1].requestFocus();

            return KeyEventResult.handled;
          }

          return KeyEventResult.ignored;
        },
        child: TextField(
          controller: _otpControllers[index],
          focusNode: _focusNodes[index],
          keyboardType: TextInputType.number,
          textInputAction: index == 5
              ? TextInputAction.done
              : TextInputAction.next,
          textAlign: TextAlign.center,
          maxLength: 1,
          maxLengthEnforcement:
          MaxLengthEnforcement.enforced,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(1),
          ],
          onTap: () {
            _otpControllers[index].selection =
                TextSelection(
                  baseOffset: 0,
                  extentOffset:
                  _otpControllers[index].text.length,
                );
          },
          onTapOutside: (event) {
            FocusManager.instance.primaryFocus?.unfocus();
          },
          onSubmitted: (_) {
            if (index == 5) {
              _verifyOtp();
            }
          },
          style: const TextStyle(
            color: Color(0xFF07172E),
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
          decoration: InputDecoration(
            counterText: '',
            filled: true,
            fillColor: Colors.white,
            contentPadding: EdgeInsets.zero,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: Color(0xFFDCE3EF),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: Color(0xFFDCE3EF),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: Color(0xFF075BDE),
                width: 1.5,
              ),
            ),
          ),
          onChanged: (value) {
            if (value.isEmpty) return;

            if (index < 5) {
              Future<void>.delayed(
                const Duration(milliseconds: 50),
                    () {
                  if (!mounted) return;

                  _focusNodes[index + 1].requestFocus();
                },
              );
            } else {
              Future<void>.delayed(
                const Duration(milliseconds: 50),
                    () {
                  if (!mounted) return;

                  FocusManager.instance.primaryFocus
                      ?.unfocus();
                },
              );
            }
          },
        ),
      ),
    );
  }
}
