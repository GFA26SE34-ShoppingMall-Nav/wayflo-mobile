import 'package:wayflo_mobile/core/widgets/sky_glass.dart';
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
    return SkyPage(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SkyBack(),
            const SkyArt('lock', height: 150),
            const SkyHeading(
              'Đặt mật khẩu mới',
              'Tạo mật khẩu mới để bảo vệ tài khoản WayFlo của bạn.',
            ),
            const SizedBox(height: 24),
            SkyCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Mật khẩu mới',
                    style: TextStyle(
                      color: WfColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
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
                      final password = value?.trim() ?? '';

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

                  const SizedBox(height: 22),

                  const Text(
                    'Nhập lại mật khẩu mới',
                    style: TextStyle(
                      color: WfColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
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
                      final confirmPassword = value?.trim() ?? '';

                      if (confirmPassword.isEmpty) {
                        return 'Vui lòng nhập lại mật khẩu';
                      }

                      if (confirmPassword != _newPassword) {
                        return 'Hai mật khẩu chưa trùng nhau';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 22),

                  _buildPasswordRules(),

                  const SizedBox(height: 24),
                  SkyButton(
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

        style: const TextStyle(
          color: WfColors.textHeading,
          fontSize: 16,
          letterSpacing: 0,
        ),

        decoration: SkyGlass.input(
          hint: 'Nhập mật khẩu',
          suffix: IconButton(
            tooltip: obscureText ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
            onPressed: onVisibilityPressed,
            icon: Icon(
              obscureText
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPasswordRules() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: WfColors.backgroundSubtle,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Mật khẩu cần có:',
            style: TextStyle(
              color: WfColors.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 8),

          _PasswordRule(
            text: 'Tối thiểu 8 ký tự',
            isCompleted: _hasMinimumLength,
          ),

          const SizedBox(height: 5),

          _PasswordRule(
            text: 'Bao gồm cả chữ in hoa và in thường',
            isCompleted: _hasUpperAndLowercase,
          ),

          const SizedBox(height: 5),

          _PasswordRule(
            text: 'Có ít nhất 1 chữ số hoặc ký tự đặc biệt',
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
    final color = isCompleted ? WfColors.statusSuccess : WfColors.textMuted;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: isCompleted ? WfColors.statusSuccess : Colors.transparent,
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 1.5),
          ),
          child: isCompleted
              ? const Icon(Icons.check_rounded, color: Colors.white, size: 11)
              : null,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 14,
              height: 1.25,
              fontWeight: isCompleted ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }
}
