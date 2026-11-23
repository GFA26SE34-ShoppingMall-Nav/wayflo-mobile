import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/login_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_flow_ui.dart';

typedef VisitorPasswordChanger =
    Future<void> Function({
      required String oldPassword,
      required String newPassword,
      required String confirmPassword,
    });

class VisitorPasswordChangePage extends StatefulWidget {
  const VisitorPasswordChangePage({
    super.key,
    this.changePassword,
    this.endSession,
    this.onSignedOut,
  });
  final VisitorPasswordChanger? changePassword;
  final Future<void> Function()? endSession;
  final VoidCallback? onSignedOut;
  @override
  State<VisitorPasswordChangePage> createState() =>
      _VisitorPasswordChangePageState();
}

class _VisitorPasswordChangePageState extends State<VisitorPasswordChangePage> {
  final _key = GlobalKey<FormState>();
  final _old = TextEditingController(),
      _next = TextEditingController(),
      _confirm = TextEditingController();
  final _hidden = [true, true, true];
  bool _busy = false, _changed = false;
  String? _error;
  @override
  void dispose() {
    _old.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (widget.changePassword == null &&
        !await AppDependencies.tokenStorage.canChangePassword()) {
      if (mounted) {
        setState(
          () => _error =
              'Tài khoản đăng nhập bằng email không được đổi mật khẩu.',
        );
      }
      return;
    }
    if (!mounted) return;
    if (_changed) {
      await _finishSignOut();
      return;
    }
    if (!_key.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await (widget.changePassword ??
          AppDependencies.authRemoteDataSource.changePassword)(
        oldPassword: _old.text.trim(),
        newPassword: _next.text.trim(),
        confirmPassword: _confirm.text.trim(),
      );
      _changed = true;
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e is AppException
              ? e.message
              : 'Chưa đổi được mật khẩu. Bạn thử lại nhé.';
        });
      }
      return;
    }
    await _finishSignOut();
  }

  Future<void> _finishSignOut() async {
    if (mounted) {
      setState(() {
        _busy = true;
        _error = null;
      });
    }
    try {
      if (widget.endSession != null) {
        await widget.endSession!();
      } else {
        await AppDependencies.logout();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Mật khẩu đã đổi. Hãy thử hoàn tất đăng xuất.';
        });
      }
      return;
    }
    if (mounted) setState(() => _busy = false);
    _old.clear();
    _next.clear();
    _confirm.clear();
    if (!mounted) return;
    await showCupertinoDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: CupertinoAlertDialog(
          title: const Text('Đã đổi mật khẩu'),
          content: const Text('Đăng nhập lại để tiếp tục.'),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.pop(context),
              child: const Text('Đăng nhập'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (widget.onSignedOut != null) {
      widget.onSignedOut!();
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginPage()),
      (_) => false,
    );
  }

  Widget _field(
    int index,
    String label,
    TextEditingController controller,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: TextFormField(
      controller: controller,
      obscureText: _hidden[index],
      enabled: !_busy,
      autocorrect: false,
      enableSuggestions: false,
      textInputAction: index == 2 ? TextInputAction.done : TextInputAction.next,
      autofillHints: [
        index == 0 ? AutofillHints.password : AutofillHints.newPassword,
      ],
      onFieldSubmitted: index == 2 ? (_) => _submit() : null,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        suffixIcon: IconButton(
          tooltip: _hidden[index] ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
          onPressed: _busy
              ? null
              : () => setState(() => _hidden[index] = !_hidden[index]),
          icon: Icon(
            _hidden[index]
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            color: WayFloTokens.brandBlue,
          ),
        ),
      ),
      validator: (value) {
        value = value?.trim();
        if (value == null || value.isEmpty) return 'Vui lòng nhập mật khẩu.';
        if (index == 1 && (value.length < 8 || value.length > 255)) {
          return 'Mật khẩu cần từ 8 đến 255 ký tự.';
        }
        if (index == 1 && value == _old.text.trim()) {
          return 'Mật khẩu mới cần khác mật khẩu hiện tại.';
        }
        if (index == 2 && value != _next.text.trim()) {
          return 'Mật khẩu xác nhận chưa khớp.';
        }
        return null;
      },
    ),
  );
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy && !_changed,
    child: VisitorFlowPage(
      title: 'Đổi mật khẩu',
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            24 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Form(
            key: _key,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Bảo vệ tài khoản của bạn.'),
                const SizedBox(height: 24),
                VisitorFlowCard(
                  child: Column(
                    children: [
                      _field(0, 'Mật khẩu hiện tại', _old),
                      _field(1, 'Mật khẩu mới', _next),
                      _field(2, 'Nhập lại mật khẩu mới', _confirm),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text('Tối thiểu 8 ký tự.'),
                      ),
                    ],
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: WayFloTokens.destructive),
                    ),
                  ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: WayFloActivityIndicator(radius: 8),
                          )
                        : Text(
                            _changed ? 'Hoàn tất đăng xuất' : 'Đổi mật khẩu',
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
