import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/constants/asset_constants.dart';
import 'package:wayflo_mobile/core/errors/failure.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/experience_setup_intro_page.dart';

class RegisterOtpPage extends StatefulWidget {
  final String fullName;
  final String email;

  const RegisterOtpPage({
    super.key,
    required this.fullName,
    required this.email,
  });

  @override
  State<RegisterOtpPage> createState() => _RegisterOtpPageState();
}

class _RegisterOtpPageState extends State<RegisterOtpPage> {
  static const _resendCooldownSeconds = 60;
  static const _maxResendCount = 3;
  static const _resendLockSeconds = 60 * 60;

  final List<TextEditingController> _otpControllers = List.generate(
    6,
    (_) => TextEditingController(),
  );

  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  Timer? _timer;

  int _remainingSeconds = _resendCooldownSeconds;
  int _resendCount = 0;

  bool _isVerifying = false;
  bool _isResending = false;
  bool _isResendLocked = false;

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
    return _otpControllers.map((controller) => controller.text.trim()).join();
  }

  String get _formattedTime {
    final minutes = _remainingSeconds ~/ 60;
    final seconds = _remainingSeconds % 60;

    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  void _startCountdown([int seconds = _resendCooldownSeconds]) {
    _timer?.cancel();

    if (mounted) {
      setState(() => _remainingSeconds = seconds);
    } else {
      _remainingSeconds = seconds;
    }

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() {
          _remainingSeconds = 0;
          if (_isResendLocked) {
            _isResendLocked = false;
            _resendCount = 0;
          }
        });
        return;
      }

      setState(() {
        _remainingSeconds--;
      });
    });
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
    if (_isVerifying) {
      return;
    }

    setState(() {
      _isVerifying = true;
    });

    FocusManager.instance.primaryFocus?.unfocus();

    await Future<void>.delayed(const Duration(milliseconds: 100));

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

    final result = await AppDependencies.verifyEmail(
      email: widget.email.trim(),
      token: otpCode,
    );

    if (!mounted) return;
    setState(() => _isVerifying = false);

    switch (result) {
      case Success():
        await _showSuccessDialog();
      case ResultFailure(:final failure):
        await _showWarningDialog(
          message: failure.message,
          description: 'Vui lòng kiểm tra mã trong email và thử lại.',
        );
    }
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
          insetPadding: const EdgeInsets.symmetric(horizontal: 28),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 360),
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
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
                    AssetConstants.warningAnimation,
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

                const Divider(height: 1, color: Color(0xFFEDF0F5)),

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
                      backgroundColor: const Color(0xFF075BDE),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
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
          insetPadding: const EdgeInsets.symmetric(horizontal: 28),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 360),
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

                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute<void>(
                          builder: (context) => ExperienceSetupIntroPage(
                            fullName: widget.fullName,
                            email: widget.email,
                          ),
                        ),
                        (route) => false,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF075BDE),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'TIẾP TỤC THIẾT LẬP',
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

  Future<void> _resendOtp() async {
    if (_remainingSeconds > 0 || _isResending || _isResendLocked) {
      return;
    }

    setState(() => _isResending = true);
    final result = await AppDependencies.resendVerification(
      email: widget.email.trim(),
    );

    if (!mounted) return;
    setState(() => _isResending = false);

    switch (result) {
      case Success():
        final nextResendCount = _resendCount + 1;
        setState(() {
          _resendCount = nextResendCount;
          _isVerifying = false;
          _isResendLocked = nextResendCount >= _maxResendCount;
        });
        _clearOtp();
        if (_isResendLocked) {
          _startCountdown(_resendLockSeconds);
          AppTopNotification.showInfo(
            context,
            'Bạn đã dùng hết 3 lượt gửi lại. Vui lòng chờ 1 giờ.',
          );
        } else {
          _startCountdown();
          AppTopNotification.showSuccess(
            context,
            'Mã OTP mới đã được gửi đến email của bạn.',
          );
        }
      case ResultFailure(:final failure):
        if (failure case RateLimitedFailure(
          :final retryAfterSeconds,
          :final reason,
        )) {
          final waitSeconds = retryAfterSeconds > 0
              ? retryAfterSeconds
              : (reason == 'COOLDOWN'
                    ? _resendCooldownSeconds
                    : _resendLockSeconds);

          if (reason == 'COOLDOWN') {
            _startCountdown(waitSeconds);
            AppTopNotification.showInfo(
              context,
              'Vui lòng chờ đủ 60 giây trước khi gửi lại mã.',
            );
          } else {
            setState(() {
              _isResendLocked = true;
              _resendCount = _maxResendCount;
            });
            _startCountdown(waitSeconds);
            AppTopNotification.showInfo(
              context,
              'Bạn đã dùng hết 3 lượt gửi lại. Vui lòng chờ 1 giờ.',
            );
          }
          return;
        }
        AppTopNotification.showError(context, failure.message);
    }
  }

  String get _resendLabel {
    if (_isResendLocked) {
      return 'Thử lại sau $_formattedTime';
    }
    if (_remainingSeconds > 0) {
      return 'Gửi lại mã sau $_formattedTime';
    }
    return 'Gửi lại mã xác thực';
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
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(6, (index) => _buildOtpField(index)),
              ),

              const SizedBox(height: 18),

              Row(
                children: [
                  TextButton.icon(
                    onPressed:
                        _remainingSeconds == 0 &&
                            !_isResending &&
                            !_isResendLocked
                        ? _resendOtp
                        : null,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 38),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      foregroundColor: const Color(0xFF075BDE),
                      disabledForegroundColor: const Color(0xFF7B8DAF),
                    ),
                    icon: _isResending
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(
                      _resendLabel,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (_resendCount > 0)
                    Text(
                      '$_resendCount/$_maxResendCount lần',
                      style: const TextStyle(
                        color: Color(0xFF8A93A5),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 34),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: !_isVerifying ? _verifyOtp : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF075BDE),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFF9BB6E8),
                    disabledForegroundColor: Colors.white70,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _isVerifying
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Text(
                          'XÁC NHẬN',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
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
              event.logicalKey == LogicalKeyboardKey.backspace;

          if (isBackspace && _otpControllers[index].text.isEmpty && index > 0) {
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
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onTap: () {
            _otpControllers[index].selection = TextSelection(
              baseOffset: 0,
              extentOffset: _otpControllers[index].text.length,
            );
          },
          onTapOutside: (event) {
            FocusManager.instance.primaryFocus?.unfocus();
          },
          onSubmitted: (_) {
            if (_otpCode.length == 6) {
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
              borderSide: const BorderSide(color: Color(0xFFDCE3EF)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFDCE3EF)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: Color(0xFF075BDE),
                width: 1.5,
              ),
            ),
          ),
          onChanged: (value) => _onOtpInputChanged(index, value),
        ),
      ),
    );
  }

  void _onOtpInputChanged(int index, String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) {
      _otpControllers[index].clear();
      return;
    }

    if (digits.length > 1) {
      final startIdx = digits.length >= 6 ? 0 : index;
      for (var i = 0; i < 6; i++) {
        final targetIdx = startIdx + i;
        if (targetIdx < 6 && i < digits.length) {
          _otpControllers[targetIdx].text = digits[i];
        }
      }

      if (_otpCode.length == 6) {
        FocusManager.instance.primaryFocus?.unfocus();
        _verifyOtp();
      } else {
        final lastFilledIdx = (startIdx + digits.length - 1).clamp(0, 5);
        final nextIdx = (lastFilledIdx + 1).clamp(0, 5);
        _focusNodes[nextIdx].requestFocus();
      }
      return;
    }

    _otpControllers[index].text = digits;
    _otpControllers[index].selection = const TextSelection.collapsed(offset: 1);

    if (index < 5) {
      _focusNodes[index + 1].requestFocus();
    } else {
      FocusManager.instance.primaryFocus?.unfocus();
      if (_otpCode.length == 6) {
        _verifyOtp();
      }
    }
  }
}
