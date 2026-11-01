import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/login_page.dart';
import 'package:wayflo_mobile/features/staff/data/staff_password_session.dart';
import 'package:wayflo_mobile/features/staff/data/staff_source.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_home_page.dart';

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
    this.clearSession,
    this.email,
    this.authenticate,
    this.homeBuilder,
  });
  final StaffPasswordChanger? changePassword;
  final Future<void> Function()? clearSession;
  final String? email;
  final Future<void> Function({
    required String email,
    required String password,
  })?
  authenticate;
  final WidgetBuilder? homeBuilder;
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
  String? _email, _resumePassword;
  @override
  void dispose() {
    _resumePassword = null;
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
        _email = widget.email?.trim();
        if (_email == null || _email!.isEmpty) {
          final account = await ApiStaffSource(
            AppDependencies.dioClient.dio,
          ).account();
          if (account.role != 'BUILDING_STAFF' || account.email.isEmpty) {
            throw const ServerException(
              'Không xác định được tài khoản nhân viên. Vui lòng đăng nhập lại.',
            );
          }
          _email = account.email;
        }
        await (widget.changePassword ??
            AppDependencies.authRemoteDataSource.changePassword)(
          oldPassword: _old.text,
          newPassword: _new.text,
          confirmPassword: _confirm.text,
        );
        _changed = true;
        // Memory only, retained solely for retrying session establishment.
        _resumePassword = _new.text;
        _old.clear();
        _new.clear();
        _confirm.clear();
      }
      await (widget.clearSession ?? AppDependencies.tokenStorage.clear)();
      await (widget.authenticate ??
          StaffPasswordSession(
            AppDependencies.authRemoteDataSource,
            AppDependencies.tokenStorage,
          ).authenticate)(email: _email!, password: _resumePassword!);
      _resumePassword = null;
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: widget.homeBuilder ?? (_) => const StaffHomePage(),
        ),
        (_) => false,
      );
    } on AppException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = _changed
              ? 'Mật khẩu đã đổi nhưng chưa thể mở phiên mới. Vui lòng thử tiếp tục, không cần đổi lại mật khẩu.'
              : 'Chưa thể hoàn tất. Kiểm tra kết nối rồi thử lại.',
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
    _resumePassword = null;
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
        prefixIcon: const Icon(Icons.lock_outline_rounded),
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
    child: DashVisitorTheme(
      modern: true,
      child: DashVisitorScaffold(
        background: 'ice-minimal-portrait.png',
        backgroundColor: WfDashColors.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 24),
                  const Text('Đổi mật khẩu', style: WfDashType.pageTitle),
                  const SizedBox(height: 10),
                  Text(
                    _changed
                        ? 'Mật khẩu đã đổi. Tiếp tục để mở không gian nhân viên.'
                        : 'Đổi mật khẩu tạm được cấp trước khi sử dụng không gian nhân viên. Mật khẩu mới có ít nhất 8 ký tự.',
                    style: const WfDashTextStyle.body(
                      color: WfDashColors.textSecondary,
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
                        style: const WfDashTextStyle.body(
                          color: WfDashColors.danger,
                        ),
                      ),
                    ),
                  if (_busy)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: LinearProgressIndicator(minHeight: 2),
                    ),
                  AppPrimaryButton(
                    text: _changed
                        ? 'Thử tiếp tục'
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
