import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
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
    this.titleStyle = WayFloTypography.title3,
  });
  final String title, backLabel;
  final String? subtitle;
  final VoidCallback onBack;
  final List<Widget> actions;
  final double height;
  final Color? backgroundColor;
  final TextStyle titleStyle;

  static double heightFor(BuildContext context) =>
      64 + (MediaQuery.textScalerOf(context).scale(20) - 20).clamp(0, 80);

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  Widget build(BuildContext context) => AppBar(
    backgroundColor:
        backgroundColor ??
        (ContinuousPageBackground.active(context)
            ? WayFloTokens.transparent
            : WayFloTokens.bgPrimary),
    systemOverlayStyle: backgroundColor == WayFloTokens.transparent
        ? SystemUiOverlayStyle.dark.copyWith(
            statusBarColor: WayFloTokens.transparent,
            systemStatusBarContrastEnforced: false,
          )
        : null,
    foregroundColor: WayFloTokens.ink,
    surfaceTintColor: WayFloTokens.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    toolbarHeight: height,
    titleSpacing: 0,
    leading: AppBackButton(tooltip: backLabel, onPressed: onBack),
    title: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: titleStyle,
        ),
        if (subtitle?.isNotEmpty == true) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: WayFloTypography.caption.copyWith(
              color: WayFloTokens.textMuted,
            ),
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
        backgroundColor: WayFloTokens.bgPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        scrollable: true,
        title: const Text('Dừng chỉ đường?'),
        content: const Text('Bạn có thể bắt đầu lại từ địa điểm này.'),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Tiếp tục đi'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(
              foregroundColor: WayFloTokens.dangerText,
            ),
            child: const Text('Dừng chỉ đường'),
          ),
        ],
      ),
    ) ??
    false;

double outdoorRoutePanelHeight(BuildContext context, double availableHeight) =>
    (202 +
            MediaQuery.paddingOf(context).bottom +
            (MediaQuery.textScalerOf(context).scale(14) / 14 - 1) * 100)
        .clamp(0, availableHeight * .56);

/// White navigation dock; stop remains reachable even with large text.
class OutdoorRoutePanel extends StatelessWidget {
  const OutdoorRoutePanel({
    super.key,
    required this.destination,
    required this.distance,
    required this.duration,
    required this.onStop,
    this.onStart,
    this.rerouting = false,
    this.status,
    this.remaining = false,
    this.arrival,
  });
  final String destination, distance, duration;
  final VoidCallback onStop;
  final VoidCallback? onStart;
  final bool rerouting, remaining;
  final String? status;
  final String? arrival;

  @override
  Widget build(BuildContext context) => Material(
    key: const ValueKey('outdoor-summary-surface'),
    color: WayFloTokens.bgPrimary,
    elevation: 0,
    shadowColor: WayFloTokens.shadowFloating,
    borderRadius: WayFloTokens.radiusSheet,
    clipBehavior: Clip.antiAlias,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
        child: LayoutBuilder(
          builder: (context, box) {
            final action = Tooltip(
              message: onStart == null
                  ? 'Dừng chỉ đường'
                  : 'Bắt đầu điều hướng',
              child: Semantics(
                label: onStart == null
                    ? 'Dừng chỉ đường'
                    : 'Bắt đầu điều hướng',
                button: true,
                excludeSemantics: true,
                child: onStart == null
                    ? TextButton.icon(
                        onPressed: onStop,
                        icon: const Icon(Icons.stop_rounded, size: 20),
                        label: const Text('Dừng'),
                        style: TextButton.styleFrom(
                          foregroundColor: WayFloTokens.destructive,
                          backgroundColor: WayFloTokens.bgSecondary,
                          minimumSize: const Size(104, 54),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      )
                    : FilledButton.icon(
                        onPressed: onStart,
                        icon: const Icon(Icons.navigation_rounded, size: 20),
                        label: const Text('Bắt đầu'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(132, 56),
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
                  style:
                      (box.maxWidth < 330
                              ? WayFloTypography.title1
                              : WayFloTypography.largeTitle)
                          .copyWith(
                            color: remaining
                                ? WayFloTokens.cyan
                                : WayFloTokens.ink,
                          ),
                ),
                const SizedBox(height: 2),
                Text(
                  distance.isEmpty
                      ? 'Đang cập nhật quãng đường'
                      : remaining
                      ? '$distance còn lại'
                      : '$distance · Tổng tuyến',
                  style: WayFloTypography.subheadline.copyWith(
                    color: WayFloTokens.textMuted,
                  ),
                ),
                if (arrival case final value?) ...[
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: WayFloTypography.caption.copyWith(
                      color: WayFloTokens.textMuted,
                    ),
                  ),
                ],
              ],
            );
            final place = Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const ExcludeSemantics(
                  child: Icon(
                    Icons.apartment_rounded,
                    color: WayFloTokens.textMuted,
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
                        style: WayFloTypography.headline.copyWith(
                          color: WayFloTokens.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        rerouting
                            ? 'Đang cập nhật tuyến…'
                            : status ?? 'Thời gian ước tính',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: WayFloTypography.caption.copyWith(
                          color: rerouting
                              ? WayFloTokens.actionBlue
                              : WayFloTokens.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
            if (onStart != null) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.directions_car_rounded,
                                size: 18,
                                color: WayFloTokens.textMuted,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Lộ trình ô tô',
                                  style: WayFloTypography.subheadline.copyWith(
                                    color: WayFloTokens.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 12,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                duration.isEmpty ? 'Đang tính…' : duration,
                                style: WayFloTypography.title1,
                              ),
                              Text(
                                distance,
                                style: WayFloTypography.subheadline.copyWith(
                                  color: WayFloTokens.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(width: double.infinity, child: action),
                ],
              );
            }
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
                          const Divider(
                            height: 24,
                            color: WayFloTokens.surfaceBorder,
                          ),
                          place,
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  action,
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: WayFloTokens.selectedFill,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: SingleChildScrollView(child: estimate)),
                      const SizedBox(width: 12),
                      action,
                    ],
                  ),
                ),
                const Divider(height: 18, color: WayFloTokens.surfaceBorder),
                place,
              ],
            );
          },
        ),
      ),
    ),
  );
}
