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
      Text(title, style: WfDashType.pageTitle),
      const SizedBox(height: 8),
      Text(
        description,
        style: WfDashType.body.copyWith(color: WfDashColors.textSecondary),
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
      color: WfDashColors.glassTint,
      borderRadius: WfDashRadius.all,
      border: Border.all(color: WfDashColors.cardBorder),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.mail_outline, size: 20, color: WfDashColors.primary),
        const SizedBox(width: 12),
        Expanded(child: Text(email, style: WfDashType.body)),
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: WfDashColors.glassTint,
        borderRadius: WfDashRadius.all,
        border: Border.all(color: WfDashColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: WfDashColors.selectedBackground,
                  borderRadius: WfDashRadius.all,
                ),
                child: Icon(
                  locked
                      ? Icons.lock_clock_outlined
                      : Icons.mark_email_unread_outlined,
                  size: 20,
                  color: WfDashColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      locked ? 'Đã hết lượt gửi lại' : 'Chưa nhận được mã?',
                      style: WfDashType.body.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      locked
                          ? 'Bạn có thể thử lại khi hết thời gian chờ.'
                          : 'Kiểm tra cả thư mục spam nhé.',
                      style: WfDashType.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (waiting)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  locked ? 'Thử lại sau' : 'Gửi lại sau',
                  style: WfDashType.caption,
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: const BoxDecoration(
                    color: WfDashColors.selectedBackground,
                    borderRadius: WfDashRadius.all,
                  ),
                  child: Text(
                    time,
                    style: WfDashType.caption.copyWith(
                      color: WfDashColors.primary,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                Text(
                  '·  Còn ${maximum - count} lượt gửi lại',
                  style: WfDashType.caption,
                ),
              ],
            )
          else ...[
            DashEntryButton(
              'Gửi lại mã xác thực',
              outlined: true,
              loading: loading,
              onPressed: onResend,
              icon: const Icon(Icons.refresh_rounded, size: 18),
            ),
            const SizedBox(height: 8),
            Text(
              'Còn ${maximum - count} lượt gửi lại',
              style: WfDashType.caption,
            ),
          ],
        ],
      ),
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
    shape: const RoundedRectangleBorder(borderRadius: WfDashRadius.all),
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
              style: WfDashType.cardTitle.copyWith(fontFamily: 'Geist'),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: WfDashType.body.copyWith(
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
