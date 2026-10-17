import 'package:wayflo_mobile/core/widgets/dash_entry.dart';
import 'package:wayflo_mobile/core/widgets/dash_auth.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/otp_verification_page.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _emailController.text = widget.initialEmail.trim();
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _continueToOtp() async {
    if (_isSending) return;

    FocusScope.of(context).unfocus();

    final email = _emailController.text.trim();
    if (_emailController.text != email) {
      _emailController.value = TextEditingValue(
        text: email,
        selection: TextSelection.collapsed(offset: email.length),
      );
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isSending = true);

    final result = await AppDependencies.forgotPassword(email: email);

    if (!mounted) return;
    setState(() => _isSending = false);

    switch (result) {
      case Success():
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) => OtpVerificationPage(email: email),
          ),
        );
      case ResultFailure(:final failure):
        AppTopNotification.showError(context, failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DashEntryPage(
      background: 'app-soft-blue-portrait.png',
      backgroundOpacity: .3,
      header: const DashAuthHeader(),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const DashAuthHeading(
              'Quên mật khẩu',
              'Chúng tôi sẽ gửi mã xác nhận (OTP) qua email để bạn đặt lại mật khẩu.',
            ),
            const SizedBox(height: 32),
            dashEntryLabel('Email'),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              onFieldSubmitted: (_) => _continueToOtp(),
              decoration: dashEntryInput(
                hint: 'Nhập email của bạn',
                icon: Icons.mail_outline,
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
            ),
            const SizedBox(height: 24),
            DashEntryButton(
              'Gửi mã xác nhận',
              loading: _isSending,
              onPressed: _continueToOtp,
            ),
            const SizedBox(height: 16),
            Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: const Text('Quay lại đăng nhập'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
