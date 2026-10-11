import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/constants/asset_constants.dart';
import 'package:wayflo_mobile/core/errors/failure.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/forgot_password_page.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/register_page.dart';
import 'package:wayflo_mobile/features/home/presentation/pages/home_page.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_home_page.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_activation_page.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/experience_setup_intro_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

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

    setState(() => _isLoading = true);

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
          AppTopNotification.showError(context, failure.message);
        }
    }
  }

  Future<void> _handleGoogleLogin() async {
    if (_isLoading || _isGoogleLoading) return;

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _isGoogleLoading = true);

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
          AppTopNotification.showError(context, failure.message);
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
        isCompleted = data.personalizationEnabled;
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
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FE),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildBackButton(),

                const SizedBox(height: 18),

                const Text(
                  'ĐĂNG NHẬP',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 30,
                    height: 1.1,
                    fontWeight: FontWeight.w900,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Chào mừng bạn quay lại với WayFlo',
                  style: TextStyle(
                    color: Color(0xFF626B7F),
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                  ),
                ),

                const SizedBox(height: 32),

                const Text(
                  'EMAIL',
                  style: TextStyle(
                    color: Color(0xFF263248),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 7),

                _buildEmailField(),

                const SizedBox(height: 24),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'MẬT KHẨU',
                      style: TextStyle(
                        color: Color(0xFF263248),
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    GestureDetector(
                      onTap: _openForgotPassword,
                      child: const Text(
                        'Quên mật khẩu?',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 7),

                _buildPasswordField(),

                const SizedBox(height: 28),

                _buildLoginButton(),

                const SizedBox(height: 24),

                _buildDivider(),

                const SizedBox(height: 22),

                _buildGoogleButton(),

                const SizedBox(height: 20),

                _buildRegisterSection(),
                const SizedBox(height: 8),
                Center(
                  child: TextButton.icon(
                    onPressed: _isLoading || _isGoogleLoading
                        ? null
                        : () => Navigator.push<void>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const StaffActivationPage(),
                            ),
                          ),
                    icon: const Icon(Icons.badge_outlined, size: 18),
                    label: const Text('Kích hoạt tài khoản nhân viên'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBackButton() {
    return Container(
      width: 48,
      height: 48,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: IconButton(
        onPressed: () {
          Navigator.of(context).pop();
        },
        icon: const Icon(
          Icons.arrow_back_ios_new_rounded,
          color: Color(0xFF07172E),
          size: 21,
        ),
      ),
    );
  }

  Widget _buildEmailField() {
    return TextFormField(
      controller: _emailController,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      onChanged: (_) => _clearCredentialError(),
      style: const TextStyle(color: Color(0xFF07172E), fontSize: 16),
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
        color: Color(0xFF07172E),
        fontSize: 16,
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
            color: const Color(0xFF626B7F),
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
    return InputDecoration(
      hintText: hintText,
      errorText: errorText,
      errorStyle: const TextStyle(
        color: Color(0xFFD92D20),
        fontSize: 12,
        height: 1.25,
      ),
      hintStyle: const TextStyle(
        color: Color(0xFF9AA3B5),
        fontSize: 15,
        letterSpacing: 0,
      ),
      prefixIcon: Icon(prefixIcon, color: const Color(0xFF626B7F), size: 21),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xFFEDF2FC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFF2D6BEA), width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Colors.red, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Colors.red, width: 1.5),
      ),
    );
  }

  Widget _buildLoginButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _handleLogin,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF2D6BEA),
          foregroundColor: Colors.white,
          elevation: 5,
          shadowColor: const Color(0x552D6BEA),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.4,
                ),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'ĐĂNG NHẬP',
                    maxLines: 1,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                  SizedBox(width: 7),
                  Icon(Icons.arrow_forward_rounded, size: 20),
                ],
              ),
      ),
    );
  }

  Widget _buildDivider() {
    return const Row(
      children: [
        Expanded(child: Divider(color: Color(0xFFD9E0EC), thickness: 1)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'HOẶC',
            maxLines: 1,
            style: TextStyle(
              color: Color(0xFF687286),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(child: Divider(color: Color(0xFFD9E0EC), thickness: 1)),
      ],
    );
  }

  Widget _buildGoogleButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: OutlinedButton(
        onPressed: _isLoading || _isGoogleLoading ? null : _handleGoogleLogin,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF07172E),
          side: const BorderSide(color: AppColors.border, width: 1),
          elevation: 1,
          shadowColor: const Color(0x10000000),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: _isGoogleLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  color: Color(0xFF4285F4),
                  strokeWidth: 2.4,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    AssetConstants.googleLogo,
                    width: 23,
                    height: 23,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return const Icon(
                        Icons.account_circle_outlined,
                        color: Color(0xFF4285F4),
                        size: 23,
                      );
                    },
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Tiếp tục với Google',
                    maxLines: 1,
                    style: TextStyle(
                      color: Color(0xFF07172E),
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildRegisterSection() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text(
          'Chưa có tài khoản? ',
          style: TextStyle(color: Color(0xFF737D90), fontSize: 14),
        ),
        GestureDetector(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (context) => const RegisterPage(),
              ),
            );
          },
          child: const Text(
            'Đăng ký',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
