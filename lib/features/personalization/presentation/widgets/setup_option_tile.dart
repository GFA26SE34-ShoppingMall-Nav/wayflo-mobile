import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/sky_glass.dart';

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
      color: selected ? WfColors.backgroundSubtle : Colors.white,
      borderRadius: BorderRadius.circular(WfRadius.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(WfRadius.card),
        child: Container(
          constraints: BoxConstraints(minHeight: compact ? 72 : 94),
          padding: EdgeInsets.all(compact ? 12 : 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(WfRadius.card),
            border: Border.all(
              color: selected ? WfColors.actionPrimary : WfColors.borderDefault,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: compact ? 40 : 56,
                height: compact ? 40 : 56,
                decoration: BoxDecoration(
                  color: WfColors.backgroundSubtle,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  icon,
                  color: WfColors.actionPrimary,
                  size: compact ? 24 : 30,
                ),
              ),
              SizedBox(width: compact ? 12 : 16),
              Expanded(
                child: Text(
                  title,
                  style: compact ? WfType.label : WfType.cardTitle,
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
                    ? WfColors.actionPrimary
                    : WfColors.borderControl,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
