import 'package:wayflo_mobile/core/widgets/sky_glass.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/constants/asset_constants.dart';
import 'package:wayflo_mobile/core/errors/failure.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/reset_password_page.dart';

class OtpVerificationPage extends StatefulWidget {
  final String email;

  const OtpVerificationPage({super.key, required this.email});

  @override
  State<OtpVerificationPage> createState() => _OtpVerificationPageState();
}

class _OtpVerificationPageState extends State<OtpVerificationPage> {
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

  String get _formattedTime {
    final minutes = _remainingSeconds ~/ 60;
    final seconds = _remainingSeconds % 60;

    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  String get _otpCode {
    return _otpControllers.map((controller) => controller.text.trim()).join();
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

      await _showWrongOtpDialog(
        message: 'Vui lòng nhập đầy đủ 6 số',
        description: 'Vui lòng kiểm tra và nhập đủ 6 chữ số.',
      );

      return;
    }

    final result = await AppDependencies.verifyResetOtp(
      email: widget.email.trim(),
      token: otpCode,
    );

    if (!mounted) return;

    setState(() => _isVerifying = false);

    switch (result) {
      case Success():
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) =>
                ResetPasswordPage(email: widget.email.trim(), otpCode: otpCode),
          ),
        );
      case ResultFailure(:final failure):
        await _showWrongOtpDialog(
          message: 'Mã xác thực không đúng',
          description: failure.message,
        );
    }
  }

  Future<void> _showWrongOtpDialog({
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
                    color: WfColors.textMuted,
                    fontSize: 13,
                    height: 1.5,
                    fontWeight: FontWeight.w400,
                  ),
                ),

                const SizedBox(height: 24),

                const Divider(
                  height: 1,
                  thickness: 1,
                  color: Color(0xFFEDF0F5),
                ),

                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 46,
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.of(dialogContext).pop();
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF4D576B),
                            side: const BorderSide(
                              color: WfColors.borderControl,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'ĐÓNG',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: SizedBox(
                        height: 46,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.of(dialogContext).pop();
                            _clearOtp();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: WfColors.actionPrimary,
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
                    ),
                  ],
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
    final result = await AppDependencies.forgotPassword(email: widget.email);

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
    return SkyPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SkyBack(),
          const SkyArt('envelope', height: 230),
          const SkyHeading(
            'Xác thực email',
            'Khôi phục mật khẩu. Nhập mã xác thực gồm 6 chữ số đã được gửi đến email của bạn.',
            center: true,
          ),
          const SizedBox(height: 24),
          SkyCard(
            child: Row(
              children: [
                const Icon(Icons.mail_outline, color: WfColors.actionPrimary),
                const SizedBox(width: 12),
                Expanded(child: Text(widget.email, style: WfType.cardTitle)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (context, constraints) => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var index = 0; index < 6; index++)
                  SizedBox(
                    width: (constraints.maxWidth - 40) / 6,
                    child: _buildOtpField(index),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              TextButton.icon(
                onPressed:
                    _remainingSeconds == 0 && !_isResending && !_isResendLocked
                    ? _resendOtp
                    : null,
                icon: _isResending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.schedule_outlined, size: 20),
                label: Text(_resendLabel),
              ),
              Text(
                '$_resendCount/$_maxResendCount lần',
                style: WfType.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 28),
          SkyButton(
            'Xác nhận',
            loading: _isVerifying,
            onPressed: _isResending ? null : _verifyOtp,
          ),
        ],
      ),
    );
  }

  Widget _buildOtpField(int index) {
    return SizedBox(
      height: 60,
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
            color: WfColors.textHeading,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
          decoration: InputDecoration(
            semanticCounterText: 'Số thứ ${index + 1} trong mã 6 số',
            counterText: '',
            filled: true,
            fillColor: Colors.white,
            contentPadding: EdgeInsets.zero,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: WfColors.borderControl),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: WfColors.borderControl),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: WfColors.actionPrimary,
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
