import '../widgets/auth_form_feedback.dart';
import 'package:wayflo_mobile/core/widgets/trimmed_input.dart';
import 'package:wayflo_mobile/core/utils/input_validation.dart';
import '../widgets/sky_auth_ui.dart';
import 'register_otp_page.dart';
import 'package:wayflo_mobile/features/onboarding/presentation/pages/onboarding_page.dart';
import '../../domain/entities/auth_session.dart';
import 'package:wayflo_mobile/core/widgets/dash_entry.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/constants/asset_constants.dart';
import 'package:wayflo_mobile/core/errors/failure.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/forgot_password_page.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/register_page.dart';
import 'package:wayflo_mobile/features/home/presentation/pages/home_page.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/experience_setup_intro_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.notice, this.login});

  final String? notice;
  final Future<Result<AuthSession>> Function({
    required String email,
    required String password,
  })?
  login;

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
  String? _emailApiError;
  String? _requestError;
  String? _unverifiedEmail;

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

    setState(() {
      _passwordApiError = null;
      _emailApiError = null;
    });

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _requestError = null;
      _unverifiedEmail = null;
    });

    final result = await (widget.login ?? AppDependencies.login.call)(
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
        );
      case ResultFailure(:final failure):
        if (_emailController.text.trim() != email ||
            _passwordController.text.trim() != password) {
          setState(() => _isLoading = false);
          return;
        }
        final fieldErrors = AuthFormErrors.from(failure, {'email', 'password'});
        final isInvalidCredentials =
            failure is InvalidCredentialsFailure &&
            failure.code != 'EMAIL_NOT_VERIFIED';

        setState(() {
          _isLoading = false;
          _passwordApiError =
              fieldErrors.fields['password'] ??
              (isInvalidCredentials ? failure.message : null);
          _emailApiError = fieldErrors.fields['email'];
          _unverifiedEmail = failure.code == 'EMAIL_NOT_VERIFIED'
              ? email
              : null;
        });

        if (!isInvalidCredentials) {
          setState(() => _requestError = fieldErrors.message);
        }
    }
  }

  Future<void> _handleGoogleLogin() async {
    if (_isLoading || _isGoogleLoading) return;

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _isGoogleLoading = true;
      _requestError = null;
      _unverifiedEmail = null;
    });

    final result = await AppDependencies.googleLogin();

    if (!mounted) return;
    setState(() => _isGoogleLoading = false);

    switch (result) {
      case Success(:final data):
        await _navigateAfterAuth(
          fullName: data.user.fullName,
          email: data.user.email,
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
    if (_emailApiError == null &&
        _passwordApiError == null &&
        _requestError == null &&
        _unverifiedEmail == null) {
      return;
    }
    setState(() {
      _passwordApiError = null;
      _emailApiError = null;
      _requestError = null;
      _unverifiedEmail = null;
    });
  }

  void _openVerification() {
    final email = _unverifiedEmail;
    if (email == null || _isLoading || _isGoogleLoading) return;
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => RegisterOtpPage(
          fullName: '',
          email: email,
          codeJustSent: false,
          onAuthenticated: (session) async {
            if (!mounted) return;
            await _navigateAfterAuth(
              fullName: session.user.fullName,
              email: session.user.email,
            );
          },
        ),
      ),
    );
  }

  Widget _unverifiedNotice() => AuthFormNotice(
    'Email chưa được xác thực. Nhập mã 6 số WayFlo đã gửi qua email để kích hoạt.',
    actionLabel: 'Nhập mã xác thực',
    onAction: _openVerification,
  );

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
  }) async {
    bool isCompleted = false;

    if (await AppDependencies.onboardingStorage.resetForDemoIfRequested(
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

  void _goBack() {
    FocusManager.instance.primaryFocus?.unfocus();
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const OnboardingPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: Navigator.of(context).canPop(),
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop) _goBack();
    },
    child: _buildPage(),
  );

  Widget _buildPage() => DashEntryPage(
    background: 'app-soft-blue-portrait.png',
    backgroundLayer: const SkyAuthBackground(),
    backgroundOpacity: 1,
    header: SkyAuthHeader(onBack: _goBack),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Đăng nhập',
          textAlign: TextAlign.center,
          style: WayFloTypography.title1,
        ),
        const SizedBox(height: 8),
        Text(
          'Chào mừng bạn quay lại WayFlo.',
          textAlign: TextAlign.center,
          style: WayFloTypography.body.copyWith(
            color: WfDashColors.textSecondary,
          ),
        ),
        const SizedBox(height: 24),
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.notice != null) ...[
                Text(widget.notice!, style: WayFloTypography.caption),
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
                if (_unverifiedEmail != null)
                  _unverifiedNotice()
                else
                  AuthFormNotice(_requestError!),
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
                      child: Text('Hoặc', style: WayFloTypography.caption),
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
    child: Text(text, style: WayFloTypography.body),
  );

  Widget _buildEmailField() {
    return TrimmedInput(
      child: TextFormField(
        controller: _emailController,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        onChanged: (_) => _clearCredentialError(),
        style: WayFloTypography.body.copyWith(color: WfDashColors.text),
        decoration: _inputDecoration(
          hintText: 'Nhập email của bạn',
          prefixIcon: Icons.mail_outline_rounded,
          errorText: _emailApiError,
        ),
        validator: (value) {
          final email = value?.trim() ?? '';

          if (email.isEmpty) {
            return 'Vui lòng nhập email';
          }

          if (!isValidEmail(email)) {
            return 'Email không hợp lệ, ví dụ: ten@example.com.';
          }

          return null;
        },
      ),
    );
  }

  Widget _buildPasswordField() {
    return TrimmedInput(
      child: TextFormField(
        controller: _passwordController,
        obscureText: _obscurePassword,
        textInputAction: TextInputAction.done,
        onChanged: (_) => _clearCredentialError(),
        onFieldSubmitted: (_) => _handleLogin(),
        style: WayFloTypography.body.copyWith(color: WfDashColors.text),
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
        validator: (value) =>
            PasswordValidation(value ?? '').error(strong: false),
      ),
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
      fillColor: WayFloTokens.bgSecondary,
      prefixIconColor: WfDashColors.textSecondary,
      constraints: const BoxConstraints(minHeight: 52),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      hintStyle: WayFloTypography.body.copyWith(
        color: WfDashSemantic.placeholder,
      ),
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
      const Text('Chưa có tài khoản?', style: WayFloTypography.caption),
      TextButton(
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const RegisterPage())),
        child: const Text('Đăng ký'),
      ),
    ],
  );
}
