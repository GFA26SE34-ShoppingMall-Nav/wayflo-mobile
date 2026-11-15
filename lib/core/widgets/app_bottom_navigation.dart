import 'package:wayflo_mobile/core/widgets/liquid_glass_surface.dart';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wayflo_mobile/app/theme/sky_visuals.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';

class AppNavItem {
  const AppNavItem(this.icon, this.label, {this.activeIcon});
  final IconData icon;
  final IconData? activeIcon;
  final String label;
}

double visitorTabBarHeight(BuildContext context) =>
    (52 + 18 * MediaQuery.textScalerOf(context).scale(1)).clamp(
      70,
      double.infinity,
    );

/// Shared tab navigation. Visitor opts into the restrained Apple-style bar;
/// other roles keep their established compatibility presentation.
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
  Widget build(BuildContext context) => visitorStyle
      ? _VisitorTabBar(
          items: items,
          selectedIndex: selectedIndex,
          onSelected: onSelected,
          translucent: mapStyle,
        )
      : _CompatibilityTabBar(
          items: items,
          selectedIndex: selectedIndex,
          onSelected: onSelected,
          mapStyle: mapStyle,
        );
}

class _VisitorTabBar extends StatelessWidget {
  const _VisitorTabBar({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    required this.translucent,
  });

  final List<AppNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool translucent;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          boxShadow: const [
            BoxShadow(
              color: WayFloTokens.shadowFloating,
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: BackdropFilter(
            enabled: LiquidGlassPerformanceScope.allowsBackdropBlur(context),
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    WayFloTokens.bgPrimary.withValues(
                      alpha: translucent ? .88 : .96,
                    ),
                    (translucent ? WayFloTokens.bgPrimary : WayFloTokens.bgTint)
                        .withValues(alpha: translucent ? .78 : .92),
                    (translucent
                            ? WayFloTokens.bgPrimary
                            : WayFloTokens.selectedFill)
                        .withValues(alpha: translucent ? .72 : .88),
                  ],
                ),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(
                  color: WayFloTokens.bgPrimary.withValues(alpha: .88),
                  width: 1,
                ),
              ),
              child: SizedBox(
                height: visitorTabBarHeight(context),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: List.generate(items.length, (index) {
                    final item = items[index];
                    final selected = index == selectedIndex;
                    final inactiveColor = Color.alphaBlend(
                      WayFloTokens.textSecondary,
                      colors.surface,
                    );
                    final color = selected
                        ? WayFloTokens.brandBlue
                        : inactiveColor;
                    return Expanded(
                      flex: item.label.length > 10 ? 3 : 2,
                      child: Semantics(
                        button: true,
                        selected: selected,
                        label:
                            '${item.label}, tab ${index + 1} trên ${items.length}',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            if (!selected) HapticFeedback.selectionClick();
                            onSelected(index);
                          },
                          child: SkyPress(
                            child: Center(
                              child: AnimatedContainer(
                                duration: reduceMotion
                                    ? Duration.zero
                                    : WayFloTokens.motionStandard,
                                curve: WayFloTokens.motionCurve,
                                constraints: const BoxConstraints(
                                  minWidth: 60,
                                  minHeight: 58,
                                ),
                                padding: const EdgeInsets.fromLTRB(4, 5, 4, 3),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? WayFloTokens.brandBlue.withValues(
                                          alpha: .10,
                                        )
                                      : WayFloTokens.transparent,
                                  borderRadius: BorderRadius.circular(25),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    AnimatedScale(
                                      scale: selected ? 1 : .96,
                                      duration: reduceMotion
                                          ? Duration.zero
                                          : WayFloTokens.motionFast,
                                      curve: WayFloTokens.motionCurve,
                                      child: Icon(
                                        selected
                                            ? item.activeIcon ?? item.icon
                                            : item.icon,
                                        size: selected ? 27 : 25,
                                        color: color,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Flexible(
                                      child: Text(
                                        item.label,
                                        maxLines: 2,
                                        textAlign: TextAlign.center,
                                        style: WayFloTypography.caption
                                            .copyWith(
                                              fontWeight: selected
                                                  ? WayFloTypography.semibold
                                                  : WayFloTypography.medium,
                                              color: color,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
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
      ),
    );
  }
}

class _CompatibilityTabBar extends StatelessWidget {
  const _CompatibilityTabBar({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    required this.mapStyle,
  });

  final List<AppNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool mapStyle;

  @override
  Widget build(BuildContext context) => Material(
    color: WayFloTokens.bgPrimary.withValues(alpha: mapStyle ? .92 : .98),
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
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        selected ? item.activeIcon ?? item.icon : item.icon,
                        size: 23,
                        color: selected
                            ? WfDashColors.primary
                            : WfDashColors.textSecondary,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: WayFloTypography.caption.copyWith(
                          fontWeight: selected
                              ? WayFloTypography.bold
                              : WayFloTypography.regular,
                          color: selected
                              ? WfDashColors.primary
                              : WfDashColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    ),
  );
}
