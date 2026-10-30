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
            ? null
            : WfDashColors.cardBackground,
        gradient:
            visitorStyle &&
                !(ContinuousPageBackground.active(context) && !mapStyle)
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xF7F4F9FF), Color(0xFAFFFFFF)],
              )
            : null,
        borderRadius: visitorStyle
            ? mapStyle
                  ? BorderRadius.zero
                  : const BorderRadius.vertical(top: Radius.circular(22))
            : null,
        border: ContinuousPageBackground.active(context) && !mapStyle
            ? null
            : Border(top: BorderSide(color: WfDashColors.cardBorder)),
        boxShadow:
            visitorStyle &&
                !(ContinuousPageBackground.active(context) && !mapStyle)
            ? const [
                BoxShadow(
                  color: Color(0x18102A56),
                  blurRadius: 18,
                  offset: Offset(0, -5),
                ),
              ]
            : null,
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
                        vertical: visitorStyle
                            ? 2
                            : mapStyle
                            ? 6
                            : 6,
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
                                ? EdgeInsets.all(selected ? 6 : 4)
                                : EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: mapStyle ? 0 : 2,
                                  ),
                            decoration: BoxDecoration(
                              color:
                                  selected &&
                                      (!mapStyle || visitorStyle) &&
                                      !(visitorStyle && mapStyle)
                                  ? visitorStyle
                                        ? WfDashColors.primary
                                        : WfDashColors.selectedBackground
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(
                                visitorStyle ? 10 : WfDashRadius.base,
                              ),
                            ),
                            child: visitorStyle
                                ? _VisitorNavGlyph(
                                    index: index,
                                    color: selected
                                        ? mapStyle
                                              ? WfDashColors.primary
                                              : Colors.white
                                        : const Color(0xFF18365F),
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
                          SizedBox(height: visitorStyle ? 2 : 3),
                          Text(
                            item.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: WfDashTypography.navigationLabel.copyWith(
                              fontSize: mapStyle ? 13 : 12,
                              height: mapStyle ? 18 / 13 : 1.5,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : visitorStyle
                                  ? FontWeight.w500
                                  : FontWeight.w400,
                              color: selected
                                  ? WfDashColors.primary
                                  : visitorStyle
                                  ? const Color(0xFF49617F)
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

class _VisitorNavGlyph extends StatelessWidget {
  const _VisitorNavGlyph({required this.index, required this.color});
  final int index;
  final Color color;

  static const _icons = <IconData>[
    Icons.map_outlined,
    Icons.chat_bubble_outline_rounded,
    Icons.sell_outlined,
    Icons.favorite_border_rounded,
    Icons.person_outline_rounded,
  ];

  @override
  Widget build(BuildContext context) =>
      Icon(_icons[index.clamp(0, _icons.length - 1)], size: 24, color: color);
}
