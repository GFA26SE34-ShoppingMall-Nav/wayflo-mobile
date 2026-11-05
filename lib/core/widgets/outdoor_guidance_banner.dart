import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter/material.dart';
import '../location/outdoor_guidance.dart';

double outdoorBannerHeight(BuildContext context, double available) =>
    (190 + (MediaQuery.textScalerOf(context).scale(16) / 16 - 1) * 100).clamp(
      56,
      (available * .44).clamp(56, double.infinity),
    );

/// Street instructions are only rendered from a fresh, matched GPS fix.
class OutdoorGuidanceBanner extends StatelessWidget {
  const OutdoorGuidanceBanner({
    super.key,
    required this.guidance,
    required this.destination,
    this.rerouting = false,
    this.onBack,
    this.backLabel = 'Quay lại',
  });
  final OutdoorGuidance? guidance;
  final String destination;
  final bool rerouting;
  final VoidCallback? onBack;
  final String backLabel;

  /// Only split explicit API wording; never infer a new street or maneuver.
  static (String, String) instructionCopy(OutdoorGuidanceProgress progress) {
    final distance = progress.toManeuverMeters < 15
        ? 'ngay phía trước'
        : 'sau ${outdoorDistance(progress.toManeuverMeters)}';
    final match = RegExp(
      r'^(Rẽ phải|Rẽ trái|Quay đầu)\s+(.+)$',
      caseSensitive: false,
    ).firstMatch(progress.instruction);
    if (match != null) {
      final detail = match.group(2)!;
      return (
        '${match.group(1)} $distance',
        '${detail[0].toUpperCase()}${detail.substring(1)}',
      );
    }
    return (
      progress.toManeuverMeters < 15
          ? 'Ngay phía trước'
          : 'Sau ${outdoorDistance(progress.toManeuverMeters)}',
      progress.instruction,
    );
  }

  static IconData maneuverIcon(String maneuver) {
    final value = maneuver.toLowerCase().replaceAll('-', ' ');
    if (value.contains('arriv')) return Icons.flag_rounded;
    if (value.contains('uturn') || value.contains('u turn')) {
      return Icons.u_turn_left_rounded;
    }
    if (value.contains('roundabout')) return Icons.roundabout_right_rounded;
    if (value.contains('slight left')) return Icons.turn_slight_left_rounded;
    if (value.contains('slight right')) return Icons.turn_slight_right_rounded;
    if (value.contains('left')) return Icons.turn_left_rounded;
    if (value.contains('right')) return Icons.turn_right_rounded;
    return Icons.straight_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final g = guidance;
    final tracking =
        !rerouting &&
        g?.available == true &&
        g?.state == OutdoorFixState.tracking &&
        g?.progress != null;
    final arrived = g?.state == OutdoorFixState.arrived;
    final String title;
    final String subtitle;
    final IconData icon;
    String? nextInstruction;
    if (rerouting) {
      title = 'Đang tính lại tuyến';
      subtitle = 'Chờ tuyến mới trước khi tiếp tục theo chỉ dẫn.';
      icon = Icons.alt_route_rounded;
    } else if (g?.available != true) {
      title = 'Chỉ có tổng quan tuyến';
      subtitle = 'Goong chưa trả về hướng dẫn từng chặng.';
      icon = Icons.route_rounded;
    } else if (arrived) {
      title = 'Đã đến điểm kết thúc tuyến';
      subtitle = destination;
      icon = Icons.flag_rounded;
    } else if (tracking) {
      final copy = instructionCopy(g!.progress!);
      title = copy.$1;
      subtitle = copy.$2;
      icon = maneuverIcon(g.progress!.maneuver);
      final nextIndex = g.progress!.stepIndex + 2;
      if (nextIndex < g.route.steps.length) {
        nextInstruction = g.route.steps[nextIndex].instruction;
      }
    } else if (g?.state == OutdoorFixState.offRoute) {
      title = 'Bạn đang ngoài tuyến';
      subtitle = 'Đang xác định vị trí để cập nhật tuyến.';
      icon = Icons.wrong_location_rounded;
    } else {
      title = g?.state == OutdoorFixState.weak
          ? 'Tín hiệu GPS chưa ổn định'
          : 'Đang xác định vị trí';
      subtitle = 'Chỉ dẫn sẽ cập nhật khi có GPS chính xác.';
      icon = Icons.gps_not_fixed_rounded;
    }
    return Material(
      key: const ValueKey('outdoor-guidance-surface'),
      color: WayFloTokens.ink,
      elevation: 6,
      shadowColor: WayFloTokens.scrim,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          icon,
                          color: WayFloTokens.bgPrimary,
                          size: 60,
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                color: WayFloTokens.bgPrimary,
                                fontSize: WayFloTypography.title1Size,
                                fontWeight: WayFloTypography.extraBold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              subtitle,
                              style: const TextStyle(
                                color: WayFloTokens.separatorOpaque,
                                fontSize: WayFloTypography.bodySize,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (nextInstruction != null) ...[
                    const Divider(
                      height: 26,
                      color: WayFloTokens.accentOverlay,
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.straight_rounded,
                          color: WayFloTokens.bgPrimary,
                          size: 28,
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Text(
                            'Sau đó $nextInstruction',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: WayFloTokens.selectedFill,
                              fontSize: WayFloTypography.bodySize,
                              fontWeight: WayFloTypography.semibold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
