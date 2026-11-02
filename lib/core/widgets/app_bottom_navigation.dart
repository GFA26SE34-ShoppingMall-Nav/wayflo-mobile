import 'dart:ui';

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
  Widget build(BuildContext context) => ClipRect(
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: mapStyle ? .84 : .78),
          border: Border(
            top: BorderSide(color: Colors.white.withValues(alpha: .92)),
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x160D213F),
              blurRadius: 18,
              offset: Offset(0, -4),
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
                                color: selected
                                    ? WfDashColors.primary.withValues(
                                        alpha: .11,
                                      )
                                    : Colors.transparent,
                                border: selected
                                    ? Border.all(
                                        color: Colors.white.withValues(
                                          alpha: .72,
                                        ),
                                      )
                                    : null,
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
                                fontSize: visitorStyle
                                    ? 11
                                    : mapStyle
                                    ? 13
                                    : 12,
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
    ),
  );
}
