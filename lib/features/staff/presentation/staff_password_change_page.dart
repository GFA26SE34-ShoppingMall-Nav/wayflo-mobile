import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/login_page.dart';
import 'package:wayflo_mobile/features/profile/domain/models/user_account.dart';
import 'staff_home_page.dart';

typedef StaffPasswordChanger =
    Future<void> Function({
      required String oldPassword,
      required String newPassword,
      required String confirmPassword,
    });

/// The backend flag is authoritative; no local first-login preference.
class StaffPasswordChangePage extends StatefulWidget {
  const StaffPasswordChangePage({
    super.key,
    this.changePassword,
    this.readProfile,
    this.onComplete,
  });
  final StaffPasswordChanger? changePassword;
  final Future<UserAccount> Function()? readProfile;
  final VoidCallback? onComplete;
  @override
  State<StaffPasswordChangePage> createState() =>
      _StaffPasswordChangePageState();
}

class _StaffPasswordChangePageState extends State<StaffPasswordChangePage> {
  final _form = GlobalKey<FormState>();
  final _old = TextEditingController(),
      _new = TextEditingController(),
      _confirm = TextEditingController();
  bool _busy = false, _changed = false;
  final _visiblePasswords = <TextEditingController>{};
  String? _error;
  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || (!_changed && !(_form.currentState?.validate() ?? false))) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (!_changed) {
        await (widget.changePassword ??
            AppDependencies.authRemoteDataSource.changePassword)(
          oldPassword: _old.text,
          newPassword: _new.text,
          confirmPassword: _confirm.text,
        );
        _changed = true;
        _old.clear();
        _new.clear();
        _confirm.clear();
      }
      // Retry the profile GET only if password changed but confirmation failed.
      final account =
          await (widget.readProfile ??
              AppDependencies.profileRemoteDataSource.getProfile)();
      if (account.role != 'BUILDING_STAFF' || account.mustChangePassword) {
        throw const ServerException(
          'Chưa xác nhận được trạng thái tài khoản. Vui lòng thử lại.',
        );
      }
      if (!mounted) return;
      if (widget.onComplete != null) {
        widget.onComplete!();
      } else {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute<void>(builder: (_) => const StaffHomePage()),
          (_) => false,
        );
      }
    } on AppException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Chưa thể hoàn tất. Kiểm tra kết nối rồi thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _logout() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await AppDependencies.logout();
    if (!mounted) return;
    if (result case ResultFailure(:final failure)) {
      setState(() {
        _busy = false;
        _error = failure.message;
      });
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginPage()),
      (_) => false,
    );
  }

  Widget _field(
    String label,
    TextEditingController controller,
    String? Function(String?) validator,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      controller: controller,
      enabled: !_busy,
      obscureText: !_visiblePasswords.contains(controller),
      enableSuggestions: false,
      autocorrect: false,
      textInputAction: controller == _confirm
          ? TextInputAction.done
          : TextInputAction.next,
      onFieldSubmitted: controller == _confirm ? (_) => _submit() : null,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        prefixIcon: const Icon(Icons.lock_outline_rounded),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        suffixIcon: IconButton(
          tooltip: _visiblePasswords.contains(controller)
              ? 'Ẩn mật khẩu'
              : 'Hiện mật khẩu',
          onPressed: _busy
              ? null
              : () => setState(() {
                  if (!_visiblePasswords.remove(controller)) {
                    _visiblePasswords.add(controller);
                  }
                }),
          icon: Icon(
            _visiblePasswords.contains(controller)
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: DiscoveryTheme(
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 24),
                  const Icon(
                    Icons.shield_outlined,
                    size: 48,
                    color: AppColors.primary,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Đổi mật khẩu',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _changed
                        ? 'Mật khẩu đã đổi. Đang xác nhận tài khoản để mở không gian nhân viên.'
                        : 'Đổi mật khẩu tạm được cấp trước khi sử dụng không gian nhân viên. Mật khẩu mới có ít nhất 8 ký tự.',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 28),
                  if (!_changed) ...[
                    _field(
                      'Mật khẩu hiện tại',
                      _old,
                      (v) => v == null || v.isEmpty
                          ? 'Nhập mật khẩu hiện tại'
                          : null,
                    ),
                    _field(
                      'Mật khẩu mới',
                      _new,
                      (v) => v == null || v.length < 8 || v.length > 255
                          ? 'Mật khẩu cần từ 8 đến 255 ký tự'
                          : v == _old.text
                          ? 'Mật khẩu mới phải khác mật khẩu hiện tại'
                          : null,
                    ),
                    _field(
                      'Xác nhận mật khẩu mới',
                      _confirm,
                      (v) => v != _new.text || v == null || v.isEmpty
                          ? 'Xác nhận mật khẩu chưa khớp'
                          : null,
                    ),
                  ],
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(
                        _error!,
                        style: const TextStyle(color: AppColors.error),
                      ),
                    ),
                  if (_busy)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: LinearProgressIndicator(minHeight: 2),
                    ),
                  AppPrimaryButton(
                    text: _changed
                        ? 'Thử xác nhận lại'
                        : 'Đổi mật khẩu và tiếp tục',
                    onPressed: _busy ? null : _submit,
                    icon: Icons.check_rounded,
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton(
                      onPressed: _busy ? null : _logout,
                      child: const Text('Đăng xuất'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
