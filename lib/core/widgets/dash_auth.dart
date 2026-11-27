import 'package:wayflo_mobile/core/widgets/wayflo_overlays.dart';
import 'package:flutter/material.dart';
import 'dash_entry.dart';

/// Shared header and form sections for registration and password recovery.
class DashAuthHeader extends StatelessWidget {
  const DashAuthHeader({super.key});
  @override
  Widget build(BuildContext context) => Row(
    children: [
      dashEntryBack(context),
      const SizedBox(width: 8),
      const Expanded(child: DashEntryBrand()),
    ],
  );
}

class DashAuthHeading extends StatelessWidget {
  const DashAuthHeading(this.title, this.description, {super.key});
  final String title, description;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: WayFloTypography.title1),
      const SizedBox(height: 8),
      Text(
        description,
        style: WayFloTypography.body.copyWith(
          color: WfDashColors.textSecondary,
        ),
      ),
    ],
  );
}

class DashAuthEmail extends StatelessWidget {
  const DashAuthEmail(this.email, {super.key});
  final String email;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: WfDashColors.cardBackground,
      borderRadius: WayFloTokens.radiusControl,
      border: Border.all(color: WfDashColors.cardBorder),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.mail_outline, size: 20, color: WfDashColors.primary),
        const SizedBox(width: 12),
        Expanded(child: Text(email, style: WayFloTypography.body)),
      ],
    ),
  );
}

/// The cooldown is information, not an unavailable grey action.
class DashOtpResend extends StatelessWidget {
  const DashOtpResend({
    super.key,
    required this.remainingSeconds,
    required this.time,
    required this.count,
    required this.maximum,
    required this.locked,
    required this.loading,
    required this.onResend,
  });
  final int remainingSeconds, count, maximum;
  final String time;
  final bool locked, loading;
  final VoidCallback onResend;

  @override
  Widget build(BuildContext context) {
    final waiting = remainingSeconds > 0 || locked;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              locked ? 'Đã hết lượt gửi lại' : 'Chưa nhận được mã?',
              style: WayFloTypography.caption.copyWith(
                color: WfDashColors.textSecondary,
              ),
            ),
            TextButton(
              onPressed: waiting || loading ? null : onResend,
              style: TextButton.styleFrom(
                foregroundColor: WfDashColors.primary,
                disabledForegroundColor: WfDashColors.textSecondary,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                minimumSize: const Size(44, 44),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: const RoundedRectangleBorder(
                  borderRadius: WayFloTokens.radiusControl,
                ),
              ),
              child: Text(
                loading
                    ? 'Đang gửi…'
                    : waiting
                    ? 'Gửi lại sau $time'
                    : 'Gửi lại mã',
                style: WayFloTypography.button,
              ),
            ),
          ],
        ),
        Text(
          'Kiểm tra thư rác · Còn ${(maximum - count).clamp(0, maximum)} lượt gửi lại',
          style: WayFloTypography.caption.copyWith(
            color: WfDashColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

Future<void> showDashAuthDialog(
  BuildContext context, {
  required String title,
  required String description,
  required String action,
  required VoidCallback onAction,
  bool success = false,
  bool allowClose = false,
}) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  barrierColor: WayFloTokens.scrim,
  builder: (dialogContext) => PopScope(
    canPop: !success,
    child: WayFloGlassDialog(
      title: Text(title),
      content: Text(description),
      icon: success
          ? Icons.check_circle_outline_rounded
          : Icons.error_outline_rounded,
      tone: success ? WayFloOverlayTone.success : WayFloOverlayTone.danger,
      stackedActions: true,
      actions: [
        FilledButton(
          onPressed: () {
            Navigator.pop(dialogContext);
            onAction();
          },
          child: Text(action),
        ),
        if (!success && allowClose)
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Đóng'),
          ),
      ],
    ),
  ),
);
