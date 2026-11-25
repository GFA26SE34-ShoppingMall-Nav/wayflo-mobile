import '../widgets/sky_auth_ui.dart';
import 'package:wayflo_mobile/core/widgets/dash_entry.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/login_page.dart';

class ResetPasswordPage extends StatefulWidget {
  final String email;
  final String otpCode;

  const ResetPasswordPage({
    super.key,
    required this.email,
    required this.otpCode,
  });

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();

  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final _newPasswordFocusNode = FocusNode();
  final _confirmPasswordFocusNode = FocusNode();

  bool _hideNewPassword = true;
  bool _hideConfirmPassword = true;
  bool _isSaving = false;

  String get _newPassword => _newPasswordController.text.trim();

  String get _confirmPassword => _confirmPasswordController.text.trim();

  bool get _hasMinimumLength {
    return _newPassword.length >= 8;
  }

  bool get _hasUpperAndLowercase {
    return RegExp(r'[A-Z]').hasMatch(_newPassword) &&
        RegExp(r'[a-z]').hasMatch(_newPassword);
  }

  bool get _hasNumberOrSpecialCharacter {
    return RegExp(r'[0-9!@#$%^&*(),.?":{}|<>_\-+=/\\]').hasMatch(_newPassword);
  }

  bool get _passwordsMatch {
    return _confirmPassword.isNotEmpty && _newPassword == _confirmPassword;
  }

  bool get _isPasswordValid {
    return _hasMinimumLength &&
        _hasUpperAndLowercase &&
        _hasNumberOrSpecialCharacter;
  }

  bool get _canSubmit {
    return _isPasswordValid && _passwordsMatch && !_isSaving;
  }

  @override
  void dispose() {
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();

    _newPasswordFocusNode.dispose();
    _confirmPasswordFocusNode.dispose();

    super.dispose();
  }

  void _onPasswordChanged(String value) {
    setState(() {});
  }

  void _onConfirmPasswordChanged(String value) {
    setState(() {});
  }

  Future<void> _savePassword() async {
    if (_isSaving) return;

    FocusManager.instance.primaryFocus?.unfocus();

    final newPassword = _newPasswordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();
    _replaceControllerText(_newPasswordController, newPassword);
    _replaceControllerText(_confirmPasswordController, confirmPassword);

    await Future<void>.delayed(const Duration(milliseconds: 50));

    if (!mounted) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (!_isPasswordValid || !_passwordsMatch) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final result = await AppDependencies.resetPassword(
      email: widget.email.trim(),
      token: widget.otpCode,
      newPassword: newPassword,
    );

    if (!mounted) return;

    setState(() {
      _isSaving = false;
    });

    switch (result) {
      case Success():
        AppTopNotification.showSuccess(
          context,
          'Đặt lại mật khẩu thành công. Bạn có thể đăng nhập ngay.',
        );
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute<void>(builder: (context) => const LoginPage()),
          (route) => false,
        );
      case ResultFailure(:final failure):
        AppTopNotification.showError(context, failure.message);
    }
  }

  void _replaceControllerText(
    TextEditingController controller,
    String normalizedText,
  ) {
    if (controller.text == normalizedText) return;

    controller.value = TextEditingValue(
      text: normalizedText,
      selection: TextSelection.collapsed(offset: normalizedText.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DashEntryPage(
      background: 'app-soft-blue-portrait.png',
      backgroundLayer: const SkyAuthBackground(),
      backgroundOpacity: 1,
      header: const SkyAuthHeader(),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SkyAuthHeading(
              'Đặt mật khẩu mới',
              'Bảo vệ tài khoản của bạn.',
            ),
            const SizedBox(height: 24),
            Padding(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mật khẩu mới',
                    style: WayFloTypography.button.copyWith(
                      color: WfDashColors.text,
                    ),
                  ),

                  const SizedBox(height: 8),

                  _buildPasswordField(
                    controller: _newPasswordController,
                    focusNode: _newPasswordFocusNode,
                    obscureText: _hideNewPassword,
                    textInputAction: TextInputAction.next,
                    onChanged: _onPasswordChanged,
                    onFieldSubmitted: (_) {
                      _confirmPasswordFocusNode.requestFocus();
                    },
                    onVisibilityPressed: () {
                      setState(() {
                        _hideNewPassword = !_hideNewPassword;
                      });
                    },
                    validator: (value) {
                      final password = value ?? '';

                      if (password.isEmpty) {
                        return 'Vui lòng nhập mật khẩu mới';
                      }

                      if (!_hasMinimumLength) {
                        return 'Mật khẩu phải có ít nhất 8 ký tự';
                      }

                      if (!_hasUpperAndLowercase) {
                        return 'Cần có cả chữ hoa và chữ thường';
                      }

                      if (!_hasNumberOrSpecialCharacter) {
                        return 'Cần có số hoặc ký tự đặc biệt';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  Text(
                    'Nhập lại mật khẩu mới',
                    style: WayFloTypography.button.copyWith(
                      color: WfDashColors.text,
                    ),
                  ),

                  const SizedBox(height: 8),

                  _buildPasswordField(
                    controller: _confirmPasswordController,
                    focusNode: _confirmPasswordFocusNode,
                    obscureText: _hideConfirmPassword,
                    textInputAction: TextInputAction.done,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    onChanged: _onConfirmPasswordChanged,
                    onFieldSubmitted: (_) {
                      if (_canSubmit) {
                        _savePassword();
                      }
                    },
                    onVisibilityPressed: () {
                      setState(() {
                        _hideConfirmPassword = !_hideConfirmPassword;
                      });
                    },
                    validator: (value) {
                      final confirmPassword = value ?? '';

                      if (confirmPassword.isEmpty) {
                        return 'Vui lòng nhập lại mật khẩu';
                      }

                      if (confirmPassword != _newPassword) {
                        return 'Hai mật khẩu chưa trùng nhau';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  _buildPasswordRules(),

                  const SizedBox(height: 24),
                  SkyAuthButton(
                    'Lưu và đăng nhập',
                    loading: _isSaving,
                    onPressed: _canSubmit ? _savePassword : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required bool obscureText,
    required TextInputAction textInputAction,
    required ValueChanged<String> onChanged,
    required ValueChanged<String> onFieldSubmitted,
    required VoidCallback onVisibilityPressed,
    required String? Function(String?) validator,
    AutovalidateMode autovalidateMode = AutovalidateMode.disabled,
  }) {
    return Focus(
      onKeyEvent: (node, event) {
        final isBackspace =
            event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.backspace;

        /*
         * Trên Flutter Web, TextField password đôi khi
         * không xoá ký tự cuối cùng. Khi chỉ còn đúng
         * một ký tự, ta chủ động xoá controller.
         */
        if (isBackspace && controller.text.length == 1) {
          controller.clear();

          // Cập nhật lại các dấu tick.
          onChanged('');

          return KeyEventResult.handled;
        }

        return KeyEventResult.ignored;
      },
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        obscureText: obscureText,
        obscuringCharacter: '•',

        // Tắt các can thiệp không cần thiết của trình duyệt.
        autofillHints: null,
        autocorrect: false,
        enableSuggestions: false,
        enableIMEPersonalizedLearning: false,

        keyboardType: TextInputType.text,
        textInputAction: textInputAction,
        onChanged: onChanged,
        onFieldSubmitted: onFieldSubmitted,
        validator: validator,
        autovalidateMode: autovalidateMode,

        onTapOutside: (event) {
          FocusManager.instance.primaryFocus?.unfocus();
        },

        style: WayFloTypography.body.copyWith(color: WfDashColors.text),

        decoration:
            dashEntryInput(
              hint: 'Nhập mật khẩu',
              icon: Icons.lock_outline,
              suffix: IconButton(
                tooltip: obscureText ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
                onPressed: onVisibilityPressed,
                icon: Icon(
                  obscureText
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
              ),
            ).copyWith(
              fillColor: WayFloTokens.bgSecondary,
              constraints: const BoxConstraints(minHeight: 52),
              prefixIconColor: WfDashColors.textSecondary,
            ),
      ),
    );
  }

  Widget _buildPasswordRules() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: WayFloTokens.transparent,
        borderRadius: WayFloTokens.radiusControl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PasswordRule(
            text: 'Tối thiểu 8 ký tự',
            isCompleted: _hasMinimumLength,
          ),

          const SizedBox(height: 5),

          _PasswordRule(
            text: 'Có chữ hoa và chữ thường',
            isCompleted: _hasUpperAndLowercase,
          ),

          const SizedBox(height: 5),

          _PasswordRule(
            text: 'Có số hoặc ký tự đặc biệt',
            isCompleted: _hasNumberOrSpecialCharacter,
          ),
        ],
      ),
    );
  }
}

class _PasswordRule extends StatelessWidget {
  final String text;
  final bool isCompleted;

  const _PasswordRule({required this.text, required this.isCompleted});

  @override
  Widget build(BuildContext context) {
    final color = isCompleted
        ? WfDashColors.success
        : WfDashColors.textSecondary;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: isCompleted
                ? WfDashColors.success
                : WayFloTokens.transparent,
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 1.5),
          ),
          child: isCompleted
              ? const Icon(
                  Icons.check_rounded,
                  color: WayFloTokens.bgPrimary,
                  size: 11,
                )
              : null,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: WayFloTypography.button.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
