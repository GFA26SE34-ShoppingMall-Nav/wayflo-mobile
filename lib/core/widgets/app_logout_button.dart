import 'dash_visitor_ui.dart';
import 'package:flutter/material.dart';

/// Shared Visitor/Staff account action; the caller owns session handling.
class AppLogoutButton extends StatelessWidget {
  const AppLogoutButton({
    super.key,
    required this.onPressed,
    this.loading = false,
  });
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: OutlinedButton(
      style: DashVisitorVisuals.actionStyle(danger: true),
      onPressed: loading ? null : onPressed,
      child: Text(loading ? 'Đang đăng xuất…' : 'Đăng xuất'),
    ),
  );
}

Future<bool> showAppLogoutConfirmation(
  BuildContext context, {
  bool dashboard = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => DashVisitorTheme(
        child: AlertDialog(
          backgroundColor: WfDashColors.cardBackground,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              dashboard ? 8 : WfDashRadius.base,
            ),
          ),
          title: const Text('Đăng xuất?'),
          content: const Text(
            'Phiên đăng nhập trên thiết bị này sẽ được đóng.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Xác nhận'),
            ),
          ],
        ),
      ),
    ) ==
    true;
