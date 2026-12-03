import '../widgets/auth_form_feedback.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import '../widgets/sky_auth_ui.dart';
import 'package:wayflo_mobile/core/widgets/dash_entry.dart';
import 'package:wayflo_mobile/core/widgets/dash_auth.dart';
import 'dart:async';
import '../../domain/entities/auth_session.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/errors/failure.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/experience_setup_intro_page.dart';

class RegisterOtpPage extends StatefulWidget {
  final String fullName;
  final String email;
  final bool codeJustSent;
  final Future<void> Function(AuthSession session)? onAuthenticated;
  final Future<Result<AuthSession>> Function({
    required String email,
    required String token,
  })?
  verify;

  const RegisterOtpPage({
    super.key,
    required this.fullName,
    required this.email,
    this.codeJustSent = true,
    this.onAuthenticated,
    this.verify,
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
  String? _otpError;
  String? _requestError;
  bool _isResending = false;
  bool _isResendLocked = false;

  @override
  void initState() {
    super.initState();

    _startCountdown(widget.codeJustSent ? _resendCooldownSeconds : 0);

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
    setState(() {
      _otpError = null;
      _requestError = null;
    });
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

      setState(() => _otpError = 'Vui lòng nhập đủ mã xác thực gồm 6 chữ số.');

      return;
    }

    final result = await (widget.verify ?? AppDependencies.verifyEmail.call)(
      email: widget.email.trim(),
      token: otpCode,
    );

    if (!mounted) return;
    setState(() => _isVerifying = false);

    switch (result) {
      case Success(:final data):
        await _showSuccessDialog(data);
      case ResultFailure(:final failure):
        final errors = AuthFormErrors.from(failure, {'token'});
        setState(() {
          _otpError = errors.fields['token'];
          _requestError = errors.message;
        });
    }
  }

  Future<void> _showSuccessDialog(AuthSession session) async {
    await showDashAuthDialog(
      context,
      title: 'Xác thực thành công!',
      description: 'Tài khoản ${widget.email} đã được xác thực.',
      action: widget.onAuthenticated != null
          ? 'Tiếp tục'
          : 'Tiếp tục thiết lập',
      success: true,
      onAction: () {
        if (widget.onAuthenticated != null) {
          unawaited(widget.onAuthenticated!(session));
          return;
        }
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute<void>(
            builder: (context) => ExperienceSetupIntroPage(
              fullName: widget.fullName.isNotEmpty
                  ? widget.fullName
                  : session.user.fullName,
              email: widget.email,
            ),
          ),
          (route) => false,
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
              'Vui lòng chờ trước khi gửi lại mã.',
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
        setState(() => _requestError = failure.message);
    }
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
    return DashEntryPage(
      background: 'app-soft-blue-portrait.png',
      backgroundLayer: const SkyAuthBackground(),
      backgroundOpacity: 1,
      header: const SkyAuthHeader(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          Center(
            child: ExcludeSemantics(
              child: Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: WayFloTokens.bgTint,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.mail_outline_rounded,
                  size: 34,
                  color: WfDashColors.primary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Center(
            child: Text(
              'Xác thực tài khoản',
              textAlign: TextAlign.center,
              style: WayFloTypography.title1,
            ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Text(
              'Nhập mã 6 số được gửi đến',
              textAlign: TextAlign.center,
              style: WayFloTypography.caption,
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              widget.email,
              textAlign: TextAlign.center,
              style: WayFloTypography.body.copyWith(
                fontWeight: WayFloTypography.semibold,
              ),
            ),
          ),
          const SizedBox(height: 28),
          LayoutBuilder(
            builder: (context, constraints) => Wrap(
              spacing: constraints.maxWidth < 304 ? 4 : 8,
              runSpacing: 8,
              children: [
                for (var index = 0; index < 6; index++)
                  SizedBox(
                    width:
                        (constraints.maxWidth -
                            (constraints.maxWidth < 304 ? 20 : 40)) /
                        6,
                    child: _buildOtpField(index),
                  ),
              ],
            ),
          ),
          if (_otpError != null)
            Padding(
              padding: const EdgeInsets.only(top: 8, left: 12),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  _otpError!,
                  style: WayFloTypography.caption.copyWith(
                    color: WayFloTokens.dangerText,
                  ),
                ),
              ),
            ),
          if (_requestError != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: AuthFormNotice(_requestError!),
            ),
          const SizedBox(height: 16),
          Center(
            child: _isResending
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: WayFloActivityIndicator(radius: 8),
                    ),
                  )
                : _remainingSeconds > 0 || _isResendLocked
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text(
                      '${_isResendLocked ? 'Tạm khóa gửi lại' : 'Gửi lại mã sau'} $_formattedTime',
                      textAlign: TextAlign.center,
                      style: WayFloTypography.caption,
                    ),
                  )
                : TextButton(
                    onPressed: _resendOtp,
                    child: const Text('Gửi lại mã'),
                  ),
          ),
          const SizedBox(height: 12),
          SkyAuthButton(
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
          style: WayFloTypography.title1.copyWith(color: WfDashColors.text),
          decoration: InputDecoration(
            semanticCounterText: 'Số thứ ${index + 1} trong mã 6 số',
            counterText: '',
            filled: true,
            fillColor: WayFloTokens.bgSecondary,
            contentPadding: EdgeInsets.zero,
            border: OutlineInputBorder(
              borderRadius: WayFloTokens.radiusControl,
              borderSide: BorderSide(
                color: _otpError != null
                    ? WayFloTokens.dangerText
                    : WfDashInput.border,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: WayFloTokens.radiusControl,
              borderSide: BorderSide(
                color: _otpError != null
                    ? WayFloTokens.dangerText
                    : WfDashInput.border,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: WayFloTokens.radiusControl,
              borderSide: BorderSide(
                color: _otpError != null
                    ? WayFloTokens.dangerText
                    : WfDashColors.primary,
                width: 2,
              ),
            ),
          ),
          onChanged: (value) => _onOtpInputChanged(index, value),
        ),
      ),
    );
  }

  void _onOtpInputChanged(int index, String value) {
    if (_otpError != null || _requestError != null) {
      setState(() {
        _otpError = null;
        _requestError = null;
      });
    }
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
