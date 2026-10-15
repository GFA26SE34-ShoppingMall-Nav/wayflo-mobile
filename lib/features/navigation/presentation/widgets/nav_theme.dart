import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:wayflo_mobile/app/theme/app_ui.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';

/// Colours of the way-finding screens: the same as the 3D page they sit on.
abstract final class NavColors {
  static const blue = WfColors.actionPrimary;
  static const ink = WfColors.textHeading;
  static const muted = WfColors.textSecondary;
  static const line = WfColors.borderDefault;
  static const tint = WfColors.backgroundSubtle;
  static const surface = WfColors.backgroundPage;
  static const green = WfColors.statusSuccess;
  static const red = WfColors.statusDanger;
  static const amber = WfColors.statusWarning;
}

/// The sheet every bottom panel of the 3D page is drawn on.
class NavPanel extends StatelessWidget {
  const NavPanel({super.key, required this.child, this.maxHeight = 340});

  final Widget child;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    return DiscoveryTheme(
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(maxHeight: maxHeight),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppUi.sheetRadius),
          ),
          boxShadow: [
            BoxShadow(
              color: Color(0x0F142540),
              blurRadius: 16,
              offset: Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: NavColors.line,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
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
        borderRadius: BorderRadius.circular(size / 3),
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
