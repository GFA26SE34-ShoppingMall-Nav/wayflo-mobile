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
      Text(title, style: EntryText.pageTitle),
      const SizedBox(height: 8),
      Text(
        description,
        style: EntryText.body.copyWith(color: WfDashColors.textSecondary),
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
      borderRadius: EntryMockupTheme.radius,
      border: Border.all(color: WfDashColors.cardBorder),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.mail_outline, size: 20, color: WfDashColors.primary),
        const SizedBox(width: 12),
        Expanded(child: Text(email, style: EntryText.body)),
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
              style: EntryText.caption.copyWith(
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
                  borderRadius: EntryMockupTheme.radius,
                ),
              ),
              child: Text(
                loading
                    ? 'Đang gửi…'
                    : waiting
                    ? 'Gửi lại sau $time'
                    : 'Gửi lại mã',
                style: EntryText.button,
              ),
            ),
          ],
        ),
        Text(
          'Kiểm tra thư rác · Còn ${(maximum - count).clamp(0, maximum)} lượt gửi lại',
          style: EntryText.caption.copyWith(color: WfDashColors.textSecondary),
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
  builder: (dialogContext) => Dialog(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    shape: const RoundedRectangleBorder(borderRadius: EntryMockupTheme.radius),
    insetPadding: const EdgeInsets.all(16),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(WfDashOverlays.padding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              success ? Icons.check_circle_outline : Icons.error_outline,
              size: 32,
              color: success ? WfDashColors.success : WfDashColors.danger,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: EntryText.cardTitle.copyWith(fontFamily: 'Geist'),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: EntryText.body.copyWith(
                fontFamily: 'Geist',
                color: WfDashColors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            DashEntryButton(
              action,
              onPressed: () {
                Navigator.of(dialogContext).pop();
                onAction();
              },
            ),
            if (allowClose) ...[
              const SizedBox(height: 8),
              DashEntryButton(
                'Đóng',
                outlined: true,
                onPressed: () => Navigator.of(dialogContext).pop(),
              ),
            ],
          ],
        ),
      ),
    ),
  ),
);
