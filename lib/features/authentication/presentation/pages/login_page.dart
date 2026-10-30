import '../widgets/sky_auth_ui.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_entry.dart';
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
    final password = _passwordController.text;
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

    if (role == 'VISITOR' &&
        await AppDependencies.onboardingStorage.resetForDemoIfRequested(
          email,
        )) {
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) =>
              ExperienceSetupIntroPage(fullName: fullName, email: email),
        ),
        (route) => false,
      );
      return;
    }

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
  Widget build(BuildContext context) => DashEntryPage(
    background: 'app-soft-blue-portrait.png',
    backgroundLayer: const SkyAuthBackground(),
    backgroundOpacity: 1,
    header: const SkyAuthHeader(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Đăng nhập',
          textAlign: TextAlign.center,
          style: EntryText.pageTitle,
        ),
        const SizedBox(height: 8),
        Text(
          'Chào mừng bạn quay lại WayFlo.',
          textAlign: TextAlign.center,
          style: EntryText.body.copyWith(color: WfDashColors.textSecondary),
        ),
        const SizedBox(height: 24),
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.notice != null) ...[
                Text(widget.notice!, style: EntryText.caption),
                const SizedBox(height: 12),
              ],
              _buildLabel('Email'),
              _buildEmailField(),
              const SizedBox(height: 16),
              _buildLabel('Mật khẩu'),
              _buildPasswordField(),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _openForgotPassword,
                  child: const Text('Quên mật khẩu?'),
                ),
              ),
              const SizedBox(height: 8),
              if (_requestError != null) ...[
                AppInlineNotice(_requestError!, error: true),
                const SizedBox(height: 12),
              ],
              _buildLoginButton(),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Row(
                  children: [
                    Expanded(child: Divider(color: WfDashColors.cardBorder)),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text('Hoặc', style: EntryText.caption),
                    ),
                    Expanded(child: Divider(color: WfDashColors.cardBorder)),
                  ],
                ),
              ),
              _buildGoogleButton(),

              const SizedBox(height: 12),
              Center(child: _buildRegisterSection()),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _buildLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(text, style: WfDashTypography.label),
  );

  Widget _buildEmailField() {
    return TextFormField(
      controller: _emailController,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      onChanged: (_) => _clearCredentialError(),
      style: const WfDashTextStyle.input(color: WfDashColors.text),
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
      style: const WfDashTextStyle.input(color: WfDashColors.text),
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
            color: WfDashColors.textSecondary,
          ),
        ),
      ),
      validator: (value) {
        final password = value ?? '';

        if (password.isEmpty) {
          return 'Vui lòng nhập mật khẩu';
        }

        if (password.length < 8 || password.length > 255) {
          return 'Mật khẩu phải có từ 8 đến 255 ký tự';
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
    return dashEntryInput(
      hint: hintText,
      icon: prefixIcon,
      suffix: suffixIcon,
      error: errorText,
    ).copyWith(
      filled: true,
      fillColor: const Color(0xFFF2F4F8),
      prefixIconColor: WfDashColors.textSecondary,
      constraints: const BoxConstraints(minHeight: 52),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      hintStyle: EntryText.input.copyWith(color: WfDashSemantic.placeholder),
    );
  }

  Widget _buildLoginButton() => SkyAuthButton(
    'Đăng nhập',
    loading: _isLoading,
    onPressed: _isGoogleLoading ? null : _handleLogin,
  );

  Widget _buildGoogleButton() => SkyAuthButton(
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
      const Text('Chưa có tài khoản?', style: EntryText.caption),
      TextButton(
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const RegisterPage())),
        child: const Text('Đăng ký'),
      ),
    ],
  );
}
