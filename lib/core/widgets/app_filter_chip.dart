import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'dash_visitor_ui.dart';

/// Identical filter geometry across differently themed discovery screens.
class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
  });
  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: math.max(40, MediaQuery.textScalerOf(context).scale(14) * 1.3 + 16),
    child: ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
      selectedColor: WfDashColors.primary,
      backgroundColor: Colors.white,
      checkmarkColor: Colors.white,
      showCheckmark: true,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      labelPadding: const EdgeInsets.symmetric(horizontal: 8),
      labelStyle: TextStyle(
        fontFamily: 'Geist',
        fontSize: 14,
        height: 1.3,
        color: selected ? Colors.white : WfDashColors.primary,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      side: BorderSide(
        color: selected ? WfDashColors.primary : const Color(0xFFBBD5FF),
      ),
    ),
  );
}
