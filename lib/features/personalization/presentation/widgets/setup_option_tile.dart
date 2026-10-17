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
  });
  final IconData icon;
  final String title;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;
  final bool multiSelect;
  @override
  Widget build(BuildContext context) => Semantics(
    checked: selected,
    inMutuallyExclusiveGroup: !multiSelect,
    button: true,
    child: Material(
      color: selected ? WfDashColors.tint100 : Colors.white,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          constraints: BoxConstraints(minHeight: compact ? 72 : 94),
          padding: const EdgeInsets.all(WfDashSpace.cardPadding),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? WfDashColors.primary : WfDashColors.cardBorder,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: compact ? 40 : 56,
                height: compact ? 40 : 56,
                decoration: BoxDecoration(
                  color: WfDashColors.tint100,
                  borderRadius: BorderRadius.circular(8),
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
                  style: compact ? WfDashType.button : WfDashType.cardTitle,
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
                color: selected ? WfDashColors.primary : WfDashInput.border,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
