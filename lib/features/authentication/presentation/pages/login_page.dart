import 'package:wayflo_mobile/core/widgets/sky_glass.dart';
import 'package:wayflo_mobile/features/authentication/presentation/widgets/auth_page_layout.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/constants/asset_constants.dart';
import 'package:wayflo_mobile/core/errors/failure.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/core/widgets/app_feedback.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/forgot_password_page.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/register_page.dart';
import 'package:wayflo_mobile/features/home/presentation/pages/home_page.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_home_page.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/experience_setup_intro_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.notice});

  final String? notice;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();

  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _isGoogleLoading = false;
  String? _passwordApiError;
  String? _requestError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (_isLoading || _isGoogleLoading) return;

    FocusScope.of(context).unfocus();

    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    _replaceControllerText(_emailController, email);
    _replaceControllerText(_passwordController, password);

    if (_passwordApiError != null) {
      setState(() => _passwordApiError = null);
    }

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _requestError = null;
    });

    final result = await AppDependencies.login(
      email: email,
      password: password,
    );

    if (!mounted) return;

    switch (result) {
      case Success(:final data):
        setState(() => _isLoading = false);
        await _navigateAfterAuth(
          fullName: data.user.fullName,
          email: data.user.email,
          role: data.user.role,
        );
      case ResultFailure(:final failure):
        final isInvalidCredentials = failure is InvalidCredentialsFailure;

        setState(() {
          _isLoading = false;
          _passwordApiError = isInvalidCredentials ? failure.message : null;
        });

        if (!isInvalidCredentials) {
          setState(() => _requestError = failure.message);
        }
    }
  }

  Future<void> _handleGoogleLogin() async {
    if (_isLoading || _isGoogleLoading) return;

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _isGoogleLoading = true;
      _requestError = null;
    });

    final result = await AppDependencies.googleLogin();

    if (!mounted) return;
    setState(() => _isGoogleLoading = false);

    switch (result) {
      case Success(:final data):
        await _navigateAfterAuth(
          fullName: data.user.fullName,
          email: data.user.email,
          role: data.user.role,
        );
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

  void _clearCredentialError() {
    if (_passwordApiError == null) return;

    setState(() => _passwordApiError = null);
  }

  void _openForgotPassword() {
    FocusManager.instance.primaryFocus?.unfocus();

    final email = _emailController.text.trim();
    _replaceControllerText(_emailController, email);

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ForgotPasswordPage(initialEmail: email),
      ),
    );
  }

  Future<void> _navigateAfterAuth({
    required String fullName,
    required String email,
    required String role,
  }) async {
    if (role == 'BUILDING_STAFF') {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const StaffHomePage()),
        (route) => false,
      );
      return;
    }
    bool isCompleted = false;

    try {
      final prefResult = await AppDependencies.getUserPreferences();
      if (prefResult case Success(:final data)) {
        isCompleted =
            data.personalizationEnabled ||
            await AppDependencies.onboardingStorage.isOnboardingCompleted(
              email,
            );
        if (isCompleted) {
          await AppDependencies.onboardingStorage.setOnboardingCompleted(email);
        }
      } else {
        isCompleted = await AppDependencies.onboardingStorage
            .isOnboardingCompleted(email);
      }
    } catch (_) {
      isCompleted = await AppDependencies.onboardingStorage
          .isOnboardingCompleted(email);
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
          builder: (_) =>
              ExperienceSetupIntroPage(fullName: fullName, email: email),
        ),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final availableHeight =
        media.size.height - media.padding.vertical - media.viewInsets.bottom;
    // Retain the original photo above the sheet. Only decorative height yields
    // on short screens; content can still scroll for keyboard/large text/errors.
    final heroHeight = AuthPageLayout.heroHeight(media);
    final sheetHeight = (availableHeight - 56 - heroHeight).clamp(
      0.0,
      double.infinity,
    );
    return SkyPage(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Row(
              children: [
                const SkyBack(),
                const SizedBox(width: 12),
                const SkyWordmark(size: 26),
              ],
            ),
          ),
          SkyArt('facade', height: heroHeight, fit: BoxFit.cover),
          IntrinsicHeight(
            child: Container(
              constraints: BoxConstraints(minHeight: sheetHeight),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Đăng nhập', style: WfType.pageTitle),
                    const SizedBox(height: 4),
                    const Text(
                      'Chào mừng bạn quay lại',
                      style: WfType.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    if (widget.notice != null) ...[
                      Text(widget.notice!, style: WfType.bodySmall),
                      const SizedBox(height: 12),
                    ],
                    _buildLabel('Email'),
                    _buildEmailField(),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text('Mật khẩu', style: WfType.label),
                          TextButton(
                            onPressed: _openForgotPassword,
                            child: const Text('Quên mật khẩu?'),
                          ),
                        ],
                      ),
                    ),
                    _buildPasswordField(),
                    const SizedBox(height: 12),
                    if (_requestError != null) ...[
                      AppInlineNotice(_requestError!, error: true),
                      const SizedBox(height: 12),
                    ],
                    _buildLoginButton(),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Divider(color: WfColors.borderDefault),
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 12),
                            child: Text('Hoặc', style: WfType.bodySmall),
                          ),
                          Expanded(
                            child: Divider(color: WfColors.borderDefault),
                          ),
                        ],
                      ),
                    ),
                    _buildGoogleButton(),
                    const Spacer(),
                    const SizedBox(height: 12),
                    Center(child: _buildRegisterSection()),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(text, style: WfType.label),
  );

  Widget _buildEmailField() {
    return TextFormField(
      controller: _emailController,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      onChanged: (_) => _clearCredentialError(),
      style: const TextStyle(color: WfColors.textHeading, fontSize: 15),
      decoration: _inputDecoration(
        hintText: 'Nhập email của bạn',
        prefixIcon: Icons.mail_outline_rounded,
      ),
      validator: (value) {
        final email = value?.trim() ?? '';

        if (email.isEmpty) {
          return 'Vui lòng nhập email';
        }

        if (!email.contains('@') || !email.contains('.')) {
          return 'Email chưa đúng định dạng';
        }

        return null;
      },
    );
  }

  Widget _buildPasswordField() {
    return TextFormField(
      controller: _passwordController,
      obscureText: _obscurePassword,
      textInputAction: TextInputAction.done,
      onChanged: (_) => _clearCredentialError(),
      onFieldSubmitted: (_) => _handleLogin(),
      style: const TextStyle(
        color: WfColors.textHeading,
        fontSize: 15,
        letterSpacing: 0,
      ),
      decoration: _inputDecoration(
        hintText: 'Nhập mật khẩu',
        prefixIcon: Icons.lock_outline_rounded,
        errorText: _passwordApiError,
        suffixIcon: IconButton(
          onPressed: () {
            setState(() {
              _obscurePassword = !_obscurePassword;
            });
          },
          icon: Icon(
            _obscurePassword
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            color: WfColors.textSecondary,
          ),
        ),
      ),
      validator: (value) {
        final password = value?.trim() ?? '';

        if (password.isEmpty) {
          return 'Vui lòng nhập mật khẩu';
        }

        if (password.length < 6) {
          return 'Mật khẩu phải có ít nhất 6 ký tự';
        }

        return null;
      },
    );
  }

  InputDecoration _inputDecoration({
    required String hintText,
    required IconData prefixIcon,
    Widget? suffixIcon,
    String? errorText,
  }) {
    return SkyGlass.input(
      hint: hintText,
      icon: prefixIcon,
      suffix: suffixIcon,
      error: errorText,
    ).copyWith(
      constraints: const BoxConstraints(minHeight: 52),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      hintStyle: WfType.bodySmall.copyWith(
        fontSize: 15,
        color: WfColors.textPlaceholder,
      ),
    );
  }

  Widget _buildLoginButton() => SkyButton(
    'Đăng nhập',
    loading: _isLoading,
    onPressed: _isGoogleLoading ? null : _handleLogin,
  );

  Widget _buildGoogleButton() => SkyButton(
    'Tiếp tục với Google',
    outlined: true,
    loading: _isGoogleLoading,
    onPressed: _isLoading ? null : _handleGoogleLogin,
    icon: Image.asset(AssetConstants.googleLogo, width: 22, height: 22),
  );

  Widget _buildRegisterSection() => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      const Text('Chưa có tài khoản?', style: WfType.bodySmall),
      TextButton(
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const RegisterPage())),
        child: const Text('Đăng ký'),
      ),
    ],
  );
}
