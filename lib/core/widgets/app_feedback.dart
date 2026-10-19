import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_design_tokens.dart';

/// Shared feedback for Visitor and Staff, without inventing data or actions.
class AppStatePanel extends StatelessWidget {
  const AppStatePanel({
    super.key,
    required this.title,
    required this.message,
    this.action,
    this.onAction,
    this.icon,
  });

  final String title, message;
  final String? action;
  final VoidCallback? onAction;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(WfDashSpace.cardPadding),
    decoration: dashScopedSurface(context),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: WfDashColors.tint100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: WfDashColors.primary, size: 26),
          ),
          const SizedBox(height: 16),
        ],
        Text(
          title,
          style: DashVisitorScope.active(context)
              ? WfDashType.cardTitle
              : WfDashType.cardTitle,
        ),
        const SizedBox(height: WfSpace.s8),
        Text(
          message,
          style: DashVisitorScope.active(context)
              ? WfDashType.body
              : WfDashType.caption,
        ),
        if (action != null && onAction != null) ...[
          const SizedBox(height: WfSpace.s20),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(onPressed: onAction, child: Text(action!)),
          ),
        ],
      ],
    ),
  );
}

class AppInlineNotice extends StatelessWidget {
  const AppInlineNotice(this.message, {super.key, this.error = false});
  final String message;
  final bool error;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(WfSpace.s16),
    decoration: BoxDecoration(
      color: error ? WfDashColors.dangerBackground : WfDashColors.tint100,
      borderRadius: BorderRadius.circular(WfDashRadius.base),
      border: Border.all(
        color: error ? WfDashSemantic.dangerBorder : WfDashColors.cardBorder,
      ),
    ),
    child: Semantics(
      liveRegion: error,
      child: Text(
        message,
        style: WfDashType.caption.copyWith(
          color: error ? WfDashColors.danger : WfDashColors.textSecondary,
        ),
      ),
    ),
  );
}

class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge(
    this.label, {
    super.key,
    this.color = WfDashColors.primary,
  });
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final tone =
        color == WfDashColors.success || color == WfDashSemantic.successText
        ? WfDashStatusTone.success
        : color == WfDashColors.danger || color == WfDashSemantic.dangerText
        ? WfDashStatusTone.danger
        : color == WfDashSemantic.warningText || color == WfDashColors.series[3]
        ? WfDashStatusTone.warning
        : color == WfDashColors.textSecondary
        ? WfDashStatusTone.neutral
        : WfDashStatusTone.info;
    final palette = WfDashStatus.palettes[tone]!;
    return Container(
      constraints: const BoxConstraints(minHeight: WfDashStatus.minHeight),
      padding: const EdgeInsets.symmetric(
        horizontal: WfDashStatus.paddingX,
        vertical: WfDashStatus.paddingY,
      ),
      decoration: BoxDecoration(
        color: palette.background,
        border: Border.all(color: palette.border),
        borderRadius: WfDashRadius.all,
      ),
      child: Text(
        label,
        style: WfDashTypography.statusLabel.copyWith(color: palette.text),
      ),
    );
  }
}
