import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/entry_mockup_theme.dart';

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
  });
  final IconData icon;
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
      color: selected ? WfDashColors.tint100 : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          constraints: BoxConstraints(minHeight: compact ? 64 : 80),
          padding: const EdgeInsets.all(WfDashSpace.cardPadding),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? WfDashColors.primary : WfDashColors.cardBorder,
              width: selected ? 2 : 1,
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
                      style: EntryText.button,
                    ),
                  ],
                )
              : Row(
                  children: [
                    Container(
                      width: compact ? 40 : 56,
                      height: compact ? 40 : 56,
                      decoration: BoxDecoration(
                        color: WfDashColors.tint100,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        icon,
                        color: WfDashColors.primary,
                        size: compact ? 24 : 30,
                      ),
                    ),
                    SizedBox(width: compact ? 12 : 16),
                    Expanded(
                      child: Text(
                        title,
                        style: compact ? EntryText.button : EntryText.cardTitle,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Icon(
                      multiSelect
                          ? (selected
                                ? Icons.check_box_rounded
                                : Icons.check_box_outline_blank_rounded)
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
