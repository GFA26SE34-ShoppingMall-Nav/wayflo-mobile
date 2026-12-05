import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/app_sheet_handle.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';

extension RouteModeIcon on RouteMode {
  IconData get icon => switch (this) {
    RouteMode.fastest => Icons.timer_outlined,
    RouteMode.avoidStairs => Icons.escalator_rounded,
    RouteMode.accessible => Icons.accessible_rounded,
  };
}

/// Colours of the way-finding screens: the same as the 3D page they sit on.
abstract final class NavColors {
  static const blue = WfDashColors.primary;
  static const ink = WfDashColors.text;
  static const muted = WayFloTokens.textMuted;
  static const line = WfDashColors.cardBorder;
  static const tint = WfDashColors.tint50;
  static const surface = WfDashColors.background;
  static const green = WfDashColors.success;
  static const red = WfDashColors.danger;
  static const amber = WfDashSemantic.warningText;
}

/// The sheet every bottom panel of the 3D page is drawn on.
class NavPanel extends StatelessWidget {
  const NavPanel({
    super.key,
    required this.child,
    this.maxHeight = 340,
    this.showHandle = true,
    this.background,
  });

  final Widget child;
  final double maxHeight;
  final bool showHandle;
  final Gradient? background;

  @override
  Widget build(BuildContext context) {
    return DashVisitorTheme(
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(
          maxHeight:
              (maxHeight * MediaQuery.textScalerOf(context).scale(14) / 14)
                  .clamp(0.0, MediaQuery.sizeOf(context).height * .85),
        ),
        decoration: BoxDecoration(
          gradient: background,
          color: WayFloTokens.bgPrimary,
          borderRadius: MapGeometry.sheet,
          boxShadow: MapGeometry.shadow,
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showHandle)
                  AppSheetHandle(height: maxHeight <= 140 ? 14 : 28),
                Flexible(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class NavBadge extends StatelessWidget {
  const NavBadge(
    this.icon, {
    super.key,
    this.color = NavColors.blue,
    this.size = 40,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: MapGeometry.control,
      ),
      child: Icon(icon, color: color, size: size * 0.55),
    );
  }
}

IconData stepIcon(RouteStep step) {
  switch (step.kind) {
    case RouteStepKind.walk:
      return switch (step.maneuver) {
        'turn_left' => Icons.turn_left_rounded,
        'turn_right' => Icons.turn_right_rounded,
        'slight_left' => Icons.turn_slight_left_rounded,
        'slight_right' => Icons.turn_slight_right_rounded,
        'u_turn' => Icons.u_turn_left_rounded,
        'depart' => Icons.straight_rounded,
        _ => Icons.directions_walk_rounded,
      };
    case RouteStepKind.arrive:
      return Icons.flag_rounded;
    case RouteStepKind.vertical:
      return switch (step.rideType) {
        'elevator' => Icons.elevator_rounded,
        'escalator' => Icons.escalator_rounded,
        _ => Icons.stairs_rounded,
      };
  }
}
