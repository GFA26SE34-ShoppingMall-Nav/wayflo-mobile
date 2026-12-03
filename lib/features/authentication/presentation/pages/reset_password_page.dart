import '../widgets/auth_form_feedback.dart';
import 'package:wayflo_mobile/core/widgets/trimmed_input.dart';
import 'package:wayflo_mobile/core/utils/input_validation.dart';
import 'package:wayflo_mobile/core/widgets/password_requirements.dart';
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
  Map<String, String> _apiErrors = {};
  String? _requestError;

  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final _newPasswordFocusNode = FocusNode();
  final _confirmPasswordFocusNode = FocusNode();

  bool _hideNewPassword = true;
  bool _hideConfirmPassword = true;
  bool _isSaving = false;

  String get _newPassword => _newPasswordController.text.trim();

  String get _confirmPassword => _confirmPasswordController.text.trim();

  bool get _passwordsMatch =>
      _confirmPassword.isNotEmpty && _newPassword == _confirmPassword;
  bool get _isPasswordValid => PasswordValidation(_newPassword).valid;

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
    setState(() {
      _apiErrors.clear();
      _requestError = null;
    });
  }

  void _onConfirmPasswordChanged(String value) {
    setState(() {
      _apiErrors.clear();
      _requestError = null;
    });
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
        final errors = AuthFormErrors.from(failure, {
          'newPassword',
          'confirmPassword',
        });
        setState(() {
          _apiErrors = errors.fields;
          _requestError = errors.message;
        });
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
                    style: WayFloTypography.subheadline.copyWith(
                      fontWeight: WayFloTypography.semibold,
                      color: WfDashColors.text,
                    ),
                  ),

                  const SizedBox(height: 6),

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
                    validator: (value) => PasswordValidation(
                      value ?? '',
                    ).error(requiredMessage: 'Vui lòng nhập mật khẩu mới'),
                  ),

                  const SizedBox(height: 16),

                  Text(
                    'Nhập lại mật khẩu mới',
                    style: WayFloTypography.subheadline.copyWith(
                      fontWeight: WayFloTypography.semibold,
                      color: WfDashColors.text,
                    ),
                  ),

                  const SizedBox(height: 6),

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
                    validator: (value) =>
                        confirmPasswordError(value, _newPassword),
                  ),

                  const SizedBox(height: 16),

                  _buildPasswordRules(),

                  const SizedBox(height: 24),
                  if (_requestError != null) ...[
                    AuthFormNotice(_requestError!),
                    const SizedBox(height: 16),
                  ],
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
    AutovalidateMode autovalidateMode = AutovalidateMode.onUserInteraction,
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
      child: TrimmedInput(
        child: TextFormField(
          controller: controller,
          forceErrorText:
              _apiErrors[controller == _newPasswordController
                  ? 'newPassword'
                  : 'confirmPassword'],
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
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                prefixIconColor: WfDashColors.textSecondary,
                suffixIconColor: WfDashColors.textSecondary,
                hintStyle: WayFloTypography.body.copyWith(
                  color: WfDashColors.textSecondary,
                ),
                errorMaxLines: 2,
                errorStyle: WayFloTypography.caption.copyWith(
                  color: WayFloTokens.dangerText,
                ),
              ),
        ),
      ),
    );
  }

  Widget _buildPasswordRules() => PasswordRequirements(password: _newPassword);
}
