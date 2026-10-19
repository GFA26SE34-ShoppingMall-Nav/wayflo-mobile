import 'package:flutter/material.dart';
import '../location/outdoor_guidance.dart';

double outdoorBannerHeight(BuildContext context, double available) =>
    (142 + (MediaQuery.textScalerOf(context).scale(16) / 16 - 1) * 90).clamp(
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
      color: Colors.white,
      elevation: 2,
      shadowColor: const Color(0x2214213D),
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Row(
              children: [
                if (onBack != null)
                  IconButton(
                    tooltip: backLabel,
                    onPressed: onBack,
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: Color(0xFF14213D),
                    ),
                  )
                else
                  const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Chỉ đường ngoài trời',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF14213D),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Divider(height: 1, color: Color(0xFFE3EAF3)),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF1FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        icon,
                        color: const Color(0xFF1460FF),
                        size: 34,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Color(0xFF14213D),
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            color: Color(0xFF526481),
                            fontSize: 16,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
