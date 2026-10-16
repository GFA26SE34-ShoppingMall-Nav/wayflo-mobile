import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_design_tokens.dart';
import 'package:wayflo_mobile/app/theme/sky_visuals.dart';

/// Shared feedback for Visitor and Staff, without inventing data or actions.
class AppStatePanel extends StatelessWidget {
  const AppStatePanel({
    super.key,
    required this.title,
    required this.message,
    this.action,
    this.onAction,
  });

  final String title, message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(WfSpace.s24),
    decoration: SkyVisuals.surface(),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: WfType.cardTitle),
        const SizedBox(height: WfSpace.s8),
        Text(message, style: WfType.bodySmall),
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
      color: error
          ? WfColors.statusDangerBackground
          : WfColors.backgroundSubtle,
      borderRadius: BorderRadius.circular(WfRadius.control),
      border: Border.all(
        color: error ? WfColors.statusDangerBorder : WfColors.borderDefault,
      ),
    ),
    child: Semantics(
      liveRegion: error,
      child: Text(
        message,
        style: WfType.bodySmall.copyWith(
          color: error ? WfColors.statusDanger : WfColors.textSecondary,
        ),
      ),
    ),
  );
}

class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge(
    this.label, {
    super.key,
    this.color = WfColors.actionPrimary,
  });
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .09),
      borderRadius: BorderRadius.circular(WfRadius.chip),
    ),
    child: Text(label, style: WfType.caption.copyWith(color: color)),
  );
}
