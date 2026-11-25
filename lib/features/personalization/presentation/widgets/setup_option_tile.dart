import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';

class SetupOptionTile extends StatelessWidget {
  const SetupOptionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.selected,
    required this.onTap,
    this.compact = false,
    this.multiSelect = false,
    this.grid = false,
    this.art,
    this.leading,
  });
  final IconData icon;
  final Widget? leading;
  final String title;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;
  final bool multiSelect;
  final bool grid;
  final String? art;
  @override
  Widget build(BuildContext context) => Semantics(
    checked: selected,
    inMutuallyExclusiveGroup: !multiSelect,
    button: true,
    child: Material(
      color: selected ? WfDashColors.tint100 : WayFloTokens.bgPrimary,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: BoxConstraints(minHeight: compact ? 60 : 80),
          padding: const EdgeInsets.all(WfDashSpace.cardPadding),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? WfDashColors.primary : WfDashColors.cardBorder,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: grid
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: Icon(
                        selected
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        color: selected
                            ? WfDashColors.primary
                            : WfDashInput.border,
                        size: 22,
                      ),
                    ),
                    if (art != null)
                      Image.asset(
                        art!,
                        height: 72,
                        width: 88,
                        fit: BoxFit.contain,
                        cacheWidth: 176,
                        errorBuilder: (_, _, _) =>
                            Icon(icon, size: 48, color: WfDashColors.primary),
                      )
                    else
                      Icon(icon, size: 48, color: WfDashColors.primary),
                    const SizedBox(height: 12),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: WayFloTypography.button,
                    ),
                  ],
                )
              : Row(
                  children: [
                    SizedBox(
                      width: compact ? 24 : 32,
                      child:
                          leading ??
                          Icon(
                            icon,
                            color: WfDashColors.primary,
                            size: compact ? 22 : 28,
                          ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        title,
                        style: compact
                            ? WayFloTypography.body
                            : WayFloTypography.headline,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Icon(
                      multiSelect
                          ? (selected
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked)
                          : (selected
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked),
                      color: selected
                          ? WfDashColors.primary
                          : WfDashInput.border,
                    ),
                  ],
                ),
        ),
      ),
    ),
  );
}
