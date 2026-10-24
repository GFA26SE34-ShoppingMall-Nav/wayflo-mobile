import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'continuous_page_background.dart';

/// Consistent drill-down header, shared by search, building and route screens.
class MapFlowAppBar extends StatelessWidget implements PreferredSizeWidget {
  const MapFlowAppBar({
    super.key,
    required this.title,
    required this.onBack,
    this.subtitle,
    this.backLabel = 'Quay lại',
    this.actions = const [],
    this.height = 64,
    this.backgroundColor,
  });
  final String title, backLabel;
  final String? subtitle;
  final VoidCallback onBack;
  final List<Widget> actions;
  final double height;
  final Color? backgroundColor;

  static double heightFor(BuildContext context) =>
      64 + (MediaQuery.textScalerOf(context).scale(20) - 20).clamp(0, 80);

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  Widget build(BuildContext context) => AppBar(
    backgroundColor:
        backgroundColor ??
        (ContinuousPageBackground.active(context)
            ? Colors.transparent
            : Colors.white),
    systemOverlayStyle: backgroundColor == Colors.transparent
        ? SystemUiOverlayStyle.dark.copyWith(
            statusBarColor: Colors.transparent,
            systemStatusBarContrastEnforced: false,
          )
        : null,
    foregroundColor: const Color(0xFF14213D),
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    toolbarHeight: height,
    titleSpacing: 0,
    leading: IconButton(
      tooltip: backLabel,
      onPressed: onBack,
      icon: const Icon(Icons.arrow_back_rounded),
    ),
    title: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        if (subtitle?.isNotEmpty == true) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: Color(0xFF526481)),
          ),
        ],
      ],
    ),
    actions: actions,
  );
}

Future<bool> confirmStopDirections(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Dừng chỉ đường?'),
        content: const Text(
          'Bạn sẽ quay lại xem địa điểm. Bạn có thể bắt đầu lại bất cứ lúc nào.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Tiếp tục đi'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
            child: const Text('Dừng chỉ đường'),
          ),
        ],
      ),
    ) ??
    false;

double outdoorRoutePanelHeight(BuildContext context, double availableHeight) =>
    (164 +
            MediaQuery.paddingOf(context).bottom +
            (MediaQuery.textScalerOf(context).scale(14) / 14 - 1) * 100)
        .clamp(0, availableHeight * .52);

/// White navigation dock; stop remains reachable even with large text.
class OutdoorRoutePanel extends StatelessWidget {
  const OutdoorRoutePanel({
    super.key,
    required this.destination,
    required this.distance,
    required this.duration,
    required this.onStop,
    this.rerouting = false,
    this.status,
    this.remaining = false,
  });
  final String destination, distance, duration;
  final VoidCallback onStop;
  final bool rerouting, remaining;
  final String? status;

  @override
  Widget build(BuildContext context) => Material(
    key: const ValueKey('outdoor-summary-surface'),
    color: Colors.white,
    elevation: 2,
    shadowColor: const Color(0x2214213D),
    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
    clipBehavior: Clip.antiAlias,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: LayoutBuilder(
          builder: (context, box) {
            final stop = Tooltip(
              message: 'Dừng chỉ đường',
              child: Semantics(
                label: 'Dừng chỉ đường',
                button: true,
                excludeSemantics: true,
                child: TextButton.icon(
                  onPressed: onStop,
                  icon: const Icon(Icons.stop_rounded, size: 20),
                  label: const Text('Dừng'),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFD62F45),
                    backgroundColor: const Color(0xFFFFF0F2),
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            );
            final estimate = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  duration.isEmpty ? 'Đang cập nhật thời gian' : duration,
                  style: TextStyle(
                    fontSize: box.maxWidth < 330 ? 24 : 26,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF14213D),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  distance.isEmpty
                      ? 'Đang cập nhật quãng đường'
                      : remaining
                      ? '$distance còn lại'
                      : '$distance · Tổng tuyến',
                  style: const TextStyle(
                    fontSize: 15,
                    color: Color(0xFF526481),
                  ),
                ),
              ],
            );
            final place = Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const ExcludeSemantics(
                  child: Icon(
                    Icons.apartment_rounded,
                    color: Color(0xFF526481),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        destination,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF14213D),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        rerouting
                            ? 'Đang cập nhật tuyến…'
                            : status ?? 'Thời gian ước tính',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: rerouting
                              ? const Color(0xFF1460FF)
                              : const Color(0xFF526481),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
            if (MediaQuery.textScalerOf(context).scale(14) > 19 ||
                box.maxHeight < 115) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          estimate,
                          const Divider(height: 24, color: Color(0xFFE3EAF3)),
                          place,
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  stop,
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: SingleChildScrollView(child: estimate)),
                      const SizedBox(width: 12),
                      stop,
                    ],
                  ),
                ),
                const Divider(height: 22, color: Color(0xFFE3EAF3)),
                place,
              ],
            );
          },
        ),
      ),
    ),
  );
}
