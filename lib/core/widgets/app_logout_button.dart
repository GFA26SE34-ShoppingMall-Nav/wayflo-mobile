import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'app_primary_button.dart';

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
  Widget build(BuildContext context) => AppPrimaryButton(
    text: loading ? 'Đang đăng xuất…' : 'Đăng xuất',
    icon: Icons.logout_rounded,
    backgroundColor: AppColors.error,
    onPressed: loading ? null : onPressed,
  );
}

Future<bool> showAppLogoutConfirmation(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Đăng xuất?'),
        content: const Text('Phiên đăng nhập trên thiết bị này sẽ được đóng.'),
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
    ) ==
    true;
