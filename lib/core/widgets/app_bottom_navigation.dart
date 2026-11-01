import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'continuous_page_background.dart';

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
    this.mapStyle = false,
    this.visitorStyle = false,
  });
  final List<AppNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool highlightBackground;
  final bool mapStyle;
  final bool visitorStyle;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: ContinuousPageBackground.active(context) && !mapStyle
            ? Colors.transparent
            : visitorStyle
            ? Colors.white
            : WfDashColors.cardBackground,
        border: ContinuousPageBackground.active(context) && !mapStyle
            ? null
            : Border(top: BorderSide(color: WfDashColors.cardBorder)),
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
                      padding: EdgeInsets.symmetric(
                        vertical: visitorStyle ? 0 : 6,
                        horizontal: 2,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (mapStyle && !visitorStyle)
                            Container(
                              width: 28,
                              height: 2,
                              margin: const EdgeInsets.only(bottom: 2),
                              color: selected
                                  ? WfDashColors.primary
                                  : Colors.transparent,
                            ),
                          AnimatedContainer(
                            duration: MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 180),
                            curve: Curves.easeOut,
                            padding: visitorStyle
                                ? const EdgeInsets.symmetric(horizontal: 8)
                                : EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: mapStyle ? 0 : 2,
                                  ),
                            decoration: BoxDecoration(
                              color:
                                  selected &&
                                      (!mapStyle || visitorStyle) &&
                                      !(visitorStyle && mapStyle)
                                  ? WfDashColors.selectedBackground
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(
                                visitorStyle ? 10 : WfDashRadius.base,
                              ),
                            ),
                            child: visitorStyle
                                ? Icon(
                                    selected
                                        ? item.activeIcon ?? item.icon
                                        : item.icon,
                                    size: 22,
                                    color: selected
                                        ? WfDashColors.primary
                                        : const Color(0xFF71839D),
                                  )
                                : Icon(
                                    selected
                                        ? item.activeIcon ?? item.icon
                                        : item.icon,
                                    size: 23,
                                    color: selected
                                        ? WfDashColors.primary
                                        : WfDashColors.textSecondary,
                                  ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            item.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: WfDashTypography.navigationLabel.copyWith(
                              fontSize: visitorStyle ? 11 : mapStyle ? 13 : 12,
                              height: visitorStyle
                                  ? 1.2
                                  : mapStyle
                                  ? 18 / 13
                                  : 1.5,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : visitorStyle
                                  ? FontWeight.w500
                                  : FontWeight.w400,
                              color: selected
                                  ? WfDashColors.primary
                                  : visitorStyle
                                  ? const Color(0xFF71839D)
                                  : WfDashColors.textSecondary,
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
