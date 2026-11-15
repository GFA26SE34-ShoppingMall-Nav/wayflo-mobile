import '../widgets/sky_auth_ui.dart';
import 'package:wayflo_mobile/core/widgets/dash_entry.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/constants/asset_constants.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/core/widgets/app_feedback.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/login_page.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/register_otp_page.dart';
import 'package:wayflo_mobile/features/home/presentation/pages/home_page.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/experience_setup_intro_page.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();

  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final _fullNameFocusNode = FocusNode();
  final _emailFocusNode = FocusNode();
  final _fieldKeys =
      <TextEditingController, GlobalKey<FormFieldState<String>>>{};
  bool _confirmTouched = false;
  GlobalKey<FormFieldState<String>> _fieldKey(
    TextEditingController controller,
  ) => _fieldKeys.putIfAbsent(
    controller,
    () => GlobalKey<FormFieldState<String>>(),
  );

  final _passwordFocusNode = FocusNode();
  final _confirmPasswordFocusNode = FocusNode();

  bool _hidePassword = true;
  bool _hideConfirmPassword = true;
  bool _agreedToTerms = false;
  bool _isRegistering = false;
  bool _isGoogleLoading = false;
  String? _requestError;

  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _privacyRecognizer;

  @override
  void initState() {
    super.initState();

    for (final (controller, focus) in [
      (_fullNameController, _fullNameFocusNode),
      (_emailController, _emailFocusNode),
      (_passwordController, _passwordFocusNode),
      (_confirmPasswordController, _confirmPasswordFocusNode),
    ]) {
      focus.addListener(() {
        if (!mounted || focus.hasFocus) return;
        if (controller == _confirmPasswordController) _confirmTouched = true;
        _fieldKeys[controller]?.currentState?.validate();
      });
    }
    _passwordController.addListener(_refreshPasswordRules);
    _confirmPasswordController.addListener(_refreshPasswordRules);

    _termsRecognizer = TapGestureRecognizer()
      ..onTap = () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Trang điều khoản dịch vụ sẽ được làm sau'),
          ),
        );
      };

    _privacyRecognizer = TapGestureRecognizer()
      ..onTap = () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Trang chính sách quyền riêng tư sẽ được làm sau'),
          ),
        );
      };
  }

  @override
  void dispose() {
    _passwordController.removeListener(_refreshPasswordRules);
    _confirmPasswordController.removeListener(_refreshPasswordRules);

    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();

    _fullNameFocusNode.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    _confirmPasswordFocusNode.dispose();

    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();

    super.dispose();
  }

  void _refreshPasswordRules() {
    if (!mounted) return;

    if (_confirmTouched) {
      _fieldKeys[_confirmPasswordController]?.currentState?.validate();
    }
    setState(() {});
  }

  String get _password => _passwordController.text;

  bool get _hasMinimumLength => _password.length >= 8;

  bool get _hasUpperAndLowercase {
    final password = _password;

    return RegExp(r'[A-Z]').hasMatch(password) &&
        RegExp(r'[a-z]').hasMatch(password);
  }

  bool get _hasNumberOrSpecialCharacter {
    return RegExp(r'[0-9!@#$%^&*(),.?":{}|<>_\-+=/\\]').hasMatch(_password);
  }

  bool _isValidEmail(String email) {
    return email.length <= 254 &&
        RegExp(
          r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
        ).hasMatch(email);
  }

  String _normalizeFullName(String value) {
    return value.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  bool _isStrongPassword(String password) {
    final hasMinimumLength = password.length >= 8;
    final hasUppercase = RegExp(r'[A-Z]').hasMatch(password);
    final hasLowercase = RegExp(r'[a-z]').hasMatch(password);
    final hasNumberOrSpecial = RegExp(
      r'[0-9!@#$%^&*(),.?":{}|<>_\-+=/\\]',
    ).hasMatch(password);

    return hasMinimumLength &&
        hasUppercase &&
        hasLowercase &&
        hasNumberOrSpecial;
  }

  Future<void> _handleRegister() async {
    if (_isRegistering || _isGoogleLoading) return;

    FocusManager.instance.primaryFocus?.unfocus();

    final fullName = _normalizeFullName(_fullNameController.text);
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    _replaceControllerText(_fullNameController, fullName);
    _replaceControllerText(_emailController, email);
    _replaceControllerText(_passwordController, password);
    _replaceControllerText(_confirmPasswordController, confirmPassword);

    await Future<void>.delayed(const Duration(milliseconds: 50));

    if (!mounted) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (!_agreedToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bạn cần đồng ý với điều khoản dịch vụ')),
      );

      return;
    }

    setState(() {
      _isRegistering = true;
      _requestError = null;
    });

    final result = await AppDependencies.registerVisitor(
      fullName: fullName,
      email: email,
      password: password,
    );

    if (!mounted) return;
    setState(() => _isRegistering = false);

    switch (result) {
      case Success(:final data):
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) =>
                RegisterOtpPage(fullName: fullName, email: data.email),
          ),
        );
      case ResultFailure(:final failure):
        setState(() => _requestError = failure.message);
    }
  }

  Future<void> _handleGoogleRegister() async {
    if (_isRegistering || _isGoogleLoading) return;

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _isGoogleLoading = true;
      _requestError = null;
    });

    final result = await AppDependencies.googleLogin();

    if (!mounted) return;
    setState(() => _isGoogleLoading = false);

    switch (result) {
      case Success(data: final authSession):
        bool isCompleted = false;

        try {
          final prefResult = await AppDependencies.getUserPreferences();
          if (prefResult case Success(data: final prefs)) {
            isCompleted = prefs.personalizationEnabled;
            if (isCompleted) {
              await AppDependencies.onboardingStorage.setOnboardingCompleted(
                authSession.user.email,
              );
            }
          } else {
            isCompleted = await AppDependencies.onboardingStorage
                .isOnboardingCompleted(authSession.user.email);
          }
        } catch (_) {
          isCompleted = await AppDependencies.onboardingStorage
              .isOnboardingCompleted(authSession.user.email);
        }

        if (!mounted) return;

        if (isCompleted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute<void>(builder: (_) => const HomePage()),
            (route) => false,
          );
        } else {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute<void>(
              builder: (_) => ExperienceSetupIntroPage(
                fullName: authSession.user.fullName,
                email: authSession.user.email,
              ),
            ),
            (route) => false,
          );
        }
      case ResultFailure(:final failure):
        if (failure.message.contains('đã hủy')) {
          AppTopNotification.showInfo(context, failure.message);
        } else {
          setState(() => _requestError = failure.message);
        }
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

  void _openLoginPage() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (context) => const LoginPage()),
    );
  }

  @override
  Widget build(BuildContext context) => DashEntryPage(
    background: 'app-soft-blue-portrait.png',
    backgroundLayer: const SkyAuthBackground(),
    backgroundOpacity: 1,

    header: const SkyAuthHeader(),
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(
            width: double.infinity,
            child: Text(
              'Tạo tài khoản',
              textAlign: TextAlign.center,
              style: WayFloTypography.title1,
            ),
          ),
          if (_requestError != null) ...[
            const SizedBox(height: 12),
            AppInlineNotice(_requestError!, error: true),
          ],
          const SizedBox(height: 4),
          const SizedBox(
            width: double.infinity,
            child: Text(
              'Bắt đầu cùng WayFlo.',
              textAlign: TextAlign.center,
              style: WayFloTypography.caption,
            ),
          ),
          const SizedBox(height: 12),
          _buildLabel('Họ và tên'),

          const SizedBox(height: 6),

          _buildTextField(
            controller: _fullNameController,
            hintText: 'Nhập họ và tên của bạn',
            prefixIcon: Icons.person_outline_rounded,
            keyboardType: TextInputType.name,
            textInputAction: TextInputAction.next,
            validator: (value) {
              final name = _normalizeFullName(value ?? '');

              if (name.isEmpty) {
                return 'Vui lòng nhập họ và tên';
              }

              if (name.length > 255) {
                return 'Họ và tên tối đa 255 ký tự';
              }

              if (name.length < 2) {
                return 'Họ và tên chưa hợp lệ';
              }

              return null;
            },
          ),

          const SizedBox(height: 8),

          _buildLabel('Email'),

          const SizedBox(height: 6),

          _buildTextField(
            controller: _emailController,
            hintText: 'Nhập email của bạn',
            prefixIcon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
            validator: (value) {
              final email = value?.trim() ?? '';

              if (email.isEmpty) {
                return 'Vui lòng nhập email';
              }

              if (!_isValidEmail(email)) {
                return 'Email chưa đúng định dạng';
              }

              return null;
            },
          ),

          const SizedBox(height: 8),

          _buildLabel('Mật khẩu'),

          const SizedBox(height: 6),

          _buildPasswordField(
            controller: _passwordController,
            focusNode: _passwordFocusNode,
            hintText: 'Nhập mật khẩu',
            obscureText: _hidePassword,
            textInputAction: TextInputAction.next,
            onVisibilityPressed: () {
              setState(() {
                _hidePassword = !_hidePassword;
              });
            },
            onSubmitted: (_) {
              _confirmPasswordFocusNode.requestFocus();
            },
            validator: (value) {
              final password = value ?? '';

              if (password.isEmpty) {
                return 'Vui lòng nhập mật khẩu';
              }

              if (RegExp(r'\s').hasMatch(password)) {
                return 'Mật khẩu không được chứa khoảng trắng';
              }

              if (password.length > 255) {
                return 'Mật khẩu tối đa 255 ký tự';
              }

              if (!_isStrongPassword(password)) {
                return 'Từ 8 ký tự, có chữ hoa, chữ thường và số hoặc ký tự đặc biệt';
              }

              return null;
            },
          ),

          const SizedBox(height: 8),

          _buildLabel('Nhập lại mật khẩu'),

          const SizedBox(height: 6),

          _buildPasswordField(
            controller: _confirmPasswordController,
            focusNode: _confirmPasswordFocusNode,
            hintText: 'Nhập lại mật khẩu',
            obscureText: _hideConfirmPassword,
            textInputAction: TextInputAction.done,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            onVisibilityPressed: () {
              setState(() {
                _hideConfirmPassword = !_hideConfirmPassword;
              });
            },
            onSubmitted: (_) {
              _handleRegister();
            },
            validator: (value) {
              final confirmPassword = value ?? '';

              if (confirmPassword.isEmpty) {
                return 'Vui lòng nhập lại mật khẩu';
              }

              if (RegExp(r'\s').hasMatch(confirmPassword)) {
                return 'Mật khẩu không được chứa khoảng trắng';
              }

              if (confirmPassword != _password) {
                return 'Hai mật khẩu chưa trùng nhau';
              }

              return null;
            },
          ),

          const SizedBox(height: 12),

          _buildPasswordRules(),

          const SizedBox(height: 12),

          _buildTermsSection(),

          const SizedBox(height: 12),

          _buildRegisterButton(),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Expanded(child: Divider(color: WfDashColors.cardBorder)),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text('Hoặc', style: WayFloTypography.caption),
                ),
                Expanded(child: Divider(color: WfDashColors.cardBorder)),
              ],
            ),
          ),

          _buildGoogleButton(),

          const SizedBox(height: 12),

          Center(child: _buildLoginSection()),
        ],
      ),
    ),
  );

  Widget _buildLabel(String text) => Text(text, style: WayFloTypography.body);

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData prefixIcon,
    required TextInputType keyboardType,
    required TextInputAction textInputAction,
    required String? Function(String?) validator,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TextFormField(
      key: _fieldKey(controller),
      focusNode: controller == _fullNameController
          ? _fullNameFocusNode
          : _emailFocusNode,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      inputFormatters: inputFormatters,
      validator: validator,
      autocorrect: false,
      onTapOutside: (event) {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      style: WayFloTypography.body.copyWith(color: WfDashColors.text),
      decoration: _inputDecoration(hintText: hintText, prefixIcon: prefixIcon),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String hintText,
    required bool obscureText,
    required TextInputAction textInputAction,
    required VoidCallback onVisibilityPressed,
    required ValueChanged<String> onSubmitted,
    required String? Function(String?) validator,
    AutovalidateMode autovalidateMode = AutovalidateMode.onUserInteraction,
  }) {
    return Focus(
      onKeyEvent: (node, event) {
        final isBackspace =
            event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.backspace;

        if (isBackspace && controller.text.length == 1) {
          controller.clear();
          return KeyEventResult.handled;
        }

        return KeyEventResult.ignored;
      },
      child: TextFormField(
        key: _fieldKey(controller),
        onChanged: (_) {
          if (controller == _confirmPasswordController) _confirmTouched = true;
        },
        controller: controller,
        focusNode: focusNode,
        obscureText: obscureText,
        obscuringCharacter: '•',
        autofillHints: null,
        autocorrect: false,
        enableSuggestions: false,
        enableIMEPersonalizedLearning: false,
        keyboardType: TextInputType.text,
        textInputAction: textInputAction,
        onFieldSubmitted: onSubmitted,
        validator: validator,
        autovalidateMode: autovalidateMode,
        onTapOutside: (event) {
          FocusManager.instance.primaryFocus?.unfocus();
        },
        style: WayFloTypography.body.copyWith(color: WfDashColors.text),
        decoration: _inputDecoration(
          hintText: hintText,
          prefixIcon: Icons.lock_outline_rounded,
          suffixIcon: IconButton(
            onPressed: onVisibilityPressed,
            icon: Icon(
              obscureText
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              color: WfDashColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hintText,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    return dashEntryInput(
      hint: hintText,
      icon: prefixIcon,
      suffix: suffixIcon,
    ).copyWith(
      filled: true,
      fillColor: WayFloTokens.bgSecondary,
      prefixIconColor: WfDashColors.textSecondary,
      errorMaxLines: 3,
      constraints: const BoxConstraints(minHeight: 52),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      hintStyle: WayFloTypography.body.copyWith(
        color: WfDashSemantic.placeholder,
      ),
    );
  }

  Widget _buildPasswordRules() => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 4),

    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PasswordRule(
          text: 'Tối thiểu 8 ký tự',
          isCompleted: _hasMinimumLength,
        ),
        const SizedBox(height: 4),
        _PasswordRule(
          text: 'Có chữ hoa và chữ thường',
          isCompleted: _hasUpperAndLowercase,
        ),
        const SizedBox(height: 4),
        _PasswordRule(
          text: 'Có số hoặc ký tự đặc biệt',
          isCompleted: _hasNumberOrSpecialCharacter,
        ),
      ],
    ),
  );

  Widget _buildTermsSection() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 48,
          height: 48,
          child: Checkbox(
            value: _agreedToTerms,
            activeColor: WfDashColors.primary,
            side: const BorderSide(color: WfDashSemantic.placeholder),
            shape: RoundedRectangleBorder(
              borderRadius: WayFloTokens.radiusControl,
            ),
            onChanged: (value) {
              setState(() {
                _agreedToTerms = value ?? false;
              });
            },
          ),
        ),

        const SizedBox(width: 4),

        Expanded(
          child: RichText(
            textScaler: MediaQuery.textScalerOf(context),
            text: TextSpan(
              style: WayFloTypography.caption.copyWith(
                color: WfDashColors.textSecondary,
              ),
              children: [
                const TextSpan(text: 'Tôi đồng ý với '),
                TextSpan(
                  text: 'Điều khoản dịch vụ',
                  recognizer: _termsRecognizer,
                  style: WayFloTypography.button.copyWith(
                    color: WfDashColors.primary,
                  ),
                ),
                const TextSpan(text: ' và '),
                TextSpan(
                  text: 'Chính sách quyền riêng tư',
                  recognizer: _privacyRecognizer,
                  style: WayFloTypography.button.copyWith(
                    color: WfDashColors.primary,
                  ),
                ),
                const TextSpan(text: ' của WayFlo.'),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRegisterButton() => SkyAuthButton(
    'Đăng ký',
    loading: _isRegistering,
    onPressed: _isGoogleLoading ? null : _handleRegister,
  );

  Widget _buildGoogleButton() => SkyAuthButton(
    'Đăng ký với Google',
    outlined: true,
    loading: _isGoogleLoading,
    onPressed: _isRegistering ? null : _handleGoogleRegister,
    icon: Image.asset(AssetConstants.googleLogo, width: 22, height: 22),
  );

  Widget _buildLoginSection() => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      const Text('Đã có tài khoản?', style: WayFloTypography.caption),
      TextButton(onPressed: _openLoginPage, child: const Text('Đăng nhập')),
    ],
  );
}

class _PasswordRule extends StatelessWidget {
  final String text;
  final bool isCompleted;

  const _PasswordRule({required this.text, required this.isCompleted});

  @override
  Widget build(BuildContext context) {
    final color = isCompleted
        ? WfDashSemantic.successText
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
                ? WfDashSemantic.successText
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
            style: WayFloTypography.caption.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
