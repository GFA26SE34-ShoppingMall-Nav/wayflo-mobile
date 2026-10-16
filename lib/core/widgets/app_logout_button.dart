import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/app/theme/sky_visuals.dart';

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
      style:
          SkyVisuals.actionStyle(
            danger: true,
            fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
          ).merge(
            OutlinedButton.styleFrom(
              foregroundColor: AppColors.error,
              side: BorderSide(color: AppColors.error.withValues(alpha: .25)),
              minimumSize: const Size(48, 48),
            ),
          ),
      onPressed: loading ? null : onPressed,
      child: Text(loading ? 'Đang đăng xuất…' : 'Đăng xuất'),
    ),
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
