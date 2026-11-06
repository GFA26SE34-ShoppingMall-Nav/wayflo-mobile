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
}) {
  if (success) {
    return _showDashAuthSuccessSheet(
      context,
      title: title,
      description: description,
      action: action,
      onAction: onAction,
    );
  }

  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => Dialog(
      backgroundColor: WayFloTokens.bgPrimary,
      surfaceTintColor: WayFloTokens.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: WayFloTokens.radiusControl,
      ),
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(WfDashOverlays.padding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.error_outline,
                size: 32,
                color: WfDashColors.danger,
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: WayFloTypography.headline.copyWith(
                  fontFamily: WayFloTokens.fontFamily,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                description,
                style: WayFloTypography.body.copyWith(
                  fontFamily: WayFloTokens.fontFamily,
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
}

Future<void> _showDashAuthSuccessSheet(
  BuildContext context, {
  required String title,
  required String description,
  required String action,
  required VoidCallback onAction,
}) => showModalBottomSheet<void>(
  context: context,
  isDismissible: false,
  enableDrag: false,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: WayFloTokens.transparent,
  barrierColor: WayFloTokens.scrim,
  builder: (sheetContext) => PopScope(
    canPop: false,
    child: Container(
      width: double.infinity,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(sheetContext).height * .78,
      ),
      decoration: const BoxDecoration(
        color: WayFloTokens.bgPrimary,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: WayFloTokens.shadowFloating,
            blurRadius: 32,
            offset: Offset(0, -8),
          ),
        ],
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          10,
          24,
          24 + MediaQuery.paddingOf(sheetContext).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 5,
              decoration: BoxDecoration(
                color: WayFloTokens.selectedFill,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 30),
            const _SuccessMedallion(),
            const SizedBox(height: 28),
            Text(
              title,
              textAlign: TextAlign.center,
              style: WayFloTypography.title1.copyWith(
                fontFamily: WayFloTokens.fontFamily,
                fontSize: WayFloTypography.title1Size,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              description,
              textAlign: TextAlign.center,
              style: WayFloTypography.body.copyWith(
                fontFamily: WayFloTokens.fontFamily,
                color: WfDashColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),
            DashEntryButton(
              action,
              onPressed: () {
                Navigator.of(sheetContext).pop();
                onAction();
              },
            ),
          ],
        ),
      ),
    ),
  ),
);

class _SuccessMedallion extends StatelessWidget {
  const _SuccessMedallion();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Xác thực hoàn tất',
    child: TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutBack,
      tween: Tween(begin: .7, end: 1),
      builder: (context, scale, child) => Transform.scale(
        scale: scale,
        child: Opacity(opacity: scale.clamp(0, 1).toDouble(), child: child),
      ),
      child: SizedBox(
        width: 132,
        height: 132,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 132,
              height: 132,
              decoration: const BoxDecoration(
                color: WayFloTokens.successFill,
                shape: BoxShape.circle,
              ),
            ),
            Container(
              width: 94,
              height: 94,
              decoration: BoxDecoration(
                color: WayFloTokens.successFill,
                shape: BoxShape.circle,
                border: Border.all(color: WayFloTokens.bgPrimary, width: 2),
              ),
            ),
            Container(
              width: 66,
              height: 66,
              decoration: const BoxDecoration(
                color: WayFloTokens.successText,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: WayFloTokens.accentOverlay,
                    blurRadius: 18,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(
                Icons.check_rounded,
                color: WayFloTokens.bgPrimary,
                size: 40,
                weight: 700,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
