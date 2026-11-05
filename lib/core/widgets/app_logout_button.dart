import 'dash_visitor_ui.dart';
import 'package:flutter/material.dart';

/// Shared Visitor/Staff account action; the caller owns session handling.
class AppLogoutButton extends StatelessWidget {
  const AppLogoutButton({
    super.key,
    required this.onPressed,
    this.loading = false,
    this.showIcon = false,
  });
  final VoidCallback? onPressed;
  final bool loading;
  final bool showIcon;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: OutlinedButton(
      style: DashVisitorVisuals.actionStyle(danger: true),
      onPressed: loading ? null : onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showIcon) ...[
            const Icon(Icons.logout_rounded, size: 22),
            const SizedBox(width: 10),
          ],
          Flexible(child: Text(loading ? 'Đang đăng xuất…' : 'Đăng xuất')),
        ],
      ),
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
          surfaceTintColor: WayFloTokens.transparent,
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
