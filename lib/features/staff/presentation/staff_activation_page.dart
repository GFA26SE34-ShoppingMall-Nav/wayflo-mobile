import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_home_page.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_widgets.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_shift_pages.dart';

class StaffActivationPage extends StatefulWidget {
  const StaffActivationPage({super.key});
  @override
  State<StaffActivationPage> createState() => _StaffActivationPageState();
}

class _StaffActivationPageState extends State<StaffActivationPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController(),
      _token = TextEditingController(),
      _password = TextEditingController(),
      _confirm = TextEditingController();
  bool _busy = false, _obscure = true, _confirmObscure = true;
  String? _error;
  @override
  void dispose() {
    for (final c in [_email, _token, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _activate() async {
    if (_busy || !(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final session =
          (await AppDependencies.authRemoteDataSource.acceptInvitation(
            email: _email.text.trim(),
            token: _token.text.trim(),
            password: _password.text,
          )).toEntity();

      if (session.user.role != 'BUILDING_STAFF' ||
          session.accessToken.isEmpty ||
          session.refreshToken.isEmpty) {
        throw const FormatException(
          'Role không hợp lệ hoặc session thiếu token.',
        );
      }
      await AppDependencies.tokenStorage.saveTokens(
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
      );
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute<void>(builder: (_) => const StaffHomePage()),
          (_) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _error =
              'Chưa kích hoạt được tài khoản Staff. Kiểm tra email, mã mời và kết nối. Nếu tài khoản đã kích hoạt, quay lại Đăng nhập.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Gửi lại mã mời khi mã cũ đã hết hạn.
  Future<void> _resend() async {
    final email = _email.text.trim();
    if (email.isEmpty) {
      setState(() => _error = 'Nhập email để gửi lại mã mời.');
      return;
    }
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AppDependencies.authRemoteDataSource.resendInvitation(email: email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Mã mời mới đã được gửi tới email của bạn.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = 'Không thể gửi lại mã. Kiểm tra email và kết nối.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => StaffScaffold(
    title: 'Kích hoạt tài khoản Staff',
    background: 'mall-heart-portrait.png',
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const StaffBuildingContext(
              name: 'Kích hoạt tài khoản Staff',
              subtitle: 'Sử dụng lời mời được quản lý hoặc chủ tòa nhà cấp.',
            ),
            const SizedBox(height: 20),
            const StaffNotice(
              'Bạn cần lời mời từ quản lý hoặc chủ tòa nhà. Nhập email nhận lời mời và mã được gửi trong email.',
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _email,
              enabled: !_busy,
              keyboardType: TextInputType.emailAddress,
              decoration: staffInput('Email nhận lời mời'),
              validator: (v) =>
                  RegExp(
                    r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                  ).hasMatch((v ?? '').trim())
                  ? null
                  : 'Nhập email hợp lệ.',
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _token,
              enabled: !_busy,
              decoration: staffInput('Mã lời mời'),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Nhập mã lời mời.' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _password,
              enabled: !_busy,
              obscureText: _obscure,
              decoration: staffInput('Mật khẩu mới').copyWith(
                suffixIcon: IconButton(
                  tooltip: 'Ẩn / hiện mật khẩu',
                  onPressed: _busy
                      ? null
                      : () => setState(() => _obscure = !_obscure),
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (v) =>
                  (v ?? '').length < 8 ? 'Mật khẩu cần ít nhất 8 ký tự.' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _confirm,
              enabled: !_busy,
              obscureText: _confirmObscure,
              decoration: staffInput('Nhập lại mật khẩu').copyWith(
                suffixIcon: IconButton(
                  tooltip: _confirmObscure
                      ? 'Hiện xác nhận mật khẩu'
                      : 'Ẩn xác nhận mật khẩu',
                  onPressed: _busy
                      ? null
                      : () =>
                            setState(() => _confirmObscure = !_confirmObscure),
                  icon: Icon(
                    _confirmObscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (v) =>
                  v != _password.text ? 'Mật khẩu chưa khớp.' : null,
            ),
            const SizedBox(height: 20),
            if (_error != null) ...[
              StaffNotice(_error!, error: true),
              const SizedBox(height: 16),
            ],
            if (_busy) const LinearProgressIndicator(minHeight: 2),
            AppPrimaryButton(
              text: _busy ? 'Đang kích hoạt…' : 'Chấp nhận lời mời',
              icon: Icons.verified_user_outlined,
              onPressed: _busy ? null : _activate,
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _busy ? null : _resend,
              child: const Text('Gửi lại mã mời'),
            ),
            TextButton(
              onPressed: _busy ? null : () => Navigator.pop(context),
              child: const Text('Đã kích hoạt? Quay lại đăng nhập'),
            ),
          ],
        ),
      ),
    ),
  );
}
