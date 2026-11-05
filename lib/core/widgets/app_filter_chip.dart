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
    height: math.max(
      WayFloTokens.minimumTouchTarget,
      MediaQuery.textScalerOf(context).scale(15) * 1.3 + 16,
    ),
    child: ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
      selectedColor: WayFloTokens.brandBlue,
      backgroundColor: WayFloTokens.bgPrimary,
      checkmarkColor: WayFloTokens.bgPrimary,
      showCheckmark: true,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      labelPadding: const EdgeInsets.symmetric(horizontal: 8),
      labelStyle: TextStyle(
        fontFamily: WayFloTokens.fontFamily,
        fontSize: WayFloTypography.subheadlineSize,
        height: 1.3,
        color: selected ? WayFloTokens.bgPrimary : WayFloTokens.brandBlue,
        fontWeight: selected
            ? WayFloTypography.semibold
            : WayFloTypography.medium,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: WayFloTokens.radiusControl,
      ),
      side: BorderSide(
        color: selected ? WayFloTokens.brandBlue : WayFloTokens.separatorOpaque,
      ),
    ),
  );
}
