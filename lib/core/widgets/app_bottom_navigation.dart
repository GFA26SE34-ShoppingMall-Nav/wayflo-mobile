import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';

class AppNavItem {
  const AppNavItem(this.icon, this.label, {this.activeIcon});
  final IconData icon;
  final IconData? activeIcon;
  final String label;
}

/// Same layout, feedback and touch targets for both mobile roles.
class AppBottomNavigation extends StatelessWidget {
  const AppBottomNavigation({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.highlightBackground = true,
  });
  final List<AppNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool highlightBackground;

  @override
  Widget build(BuildContext context) => Material(
    color: WfDashColors.cardBackground,
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: WfDashColors.cardBorder)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x121F4782),
            blurRadius: 24,
            offset: Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: dashVisitorNavigationHeight(context),
          child: Row(
            children: List.generate(items.length, (index) {
              final selected = index == selectedIndex;
              final item = items[index];
              return Expanded(
                child: Semantics(
                  selected: selected,
                  button: true,
                  child: InkWell(
                    onTap: () => onSelected(index),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 7,
                        horizontal: 2,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedContainer(
                            duration: MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 180),
                            curve: Curves.easeOut,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: selected && highlightBackground
                                  ? null
                                  : Colors.transparent,
                              gradient: selected && highlightBackground
                                  ? (DashVisitorVisuals.primaryGradient)
                                  : null,
                              borderRadius: BorderRadius.circular(
                                WfDashRadius.base,
                              ),
                            ),
                            child: Icon(
                              selected
                                  ? item.activeIcon ?? item.icon
                                  : item.icon,
                              size: 23,
                              color: selected
                                  ? highlightBackground
                                        ? Colors.white
                                        : WfDashColors.primary
                                  : WfDashColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Flexible(
                            child: Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: WfDashTypography.navigationLabel.copyWith(
                                color: selected
                                    ? WfDashColors.primary
                                    : WfDashColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    ),
  );
}
