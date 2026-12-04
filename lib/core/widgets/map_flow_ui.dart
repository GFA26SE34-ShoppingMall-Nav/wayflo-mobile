import 'package:wayflo_mobile/core/widgets/wayflo_overlays.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_network_image.dart';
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
    this.centerTitle,
  });
  final String title, backLabel;
  final String? subtitle;
  final VoidCallback onBack;
  final List<Widget> actions;
  final double height;
  final Color? backgroundColor;
  final TextStyle titleStyle;
  final bool? centerTitle;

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
    centerTitle: centerTitle,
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
      barrierColor: WayFloTokens.scrim,
      builder: (dialogContext) => WayFloGlassDialog(
        title: const Text('Dừng chỉ đường?'),
        destructiveAction: true,
        stackedActions: true,
        content: const Text('Bạn có thể bắt đầu lại từ địa điểm này.'),
        actions: [
          TextButton(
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

/// Shared route editor. Labels and callbacks always describe the same request.
class OutdoorRouteEndpointsCard extends StatelessWidget {
  const OutdoorRouteEndpointsCard({
    super.key,
    required this.origin,
    required this.destination,
    required this.onOrigin,
    required this.onDestination,
    required this.onSwap,
    this.loading = false,
  });
  final String origin, destination;
  final VoidCallback? onOrigin, onDestination, onSwap;
  final bool loading;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: WayFloTokens.bgPrimary,
      borderRadius: WayFloTokens.radiusCard,
      boxShadow: WfDashShadows.card,
    ),
    child: Material(
      color: WayFloTokens.transparent,
      borderRadius: WayFloTokens.radiusCard,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 4, 0),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _endpoint(
                    origin,
                    Icons.my_location_rounded,
                    WayFloTokens.brandBlue,
                    'Đổi điểm đi',
                    onOrigin,
                  ),
                  const Padding(
                    padding: EdgeInsets.only(left: 28),
                    child: Divider(height: 1, color: WayFloTokens.borderSubtle),
                  ),
                  _endpoint(
                    destination,
                    Icons.location_on_rounded,
                    WayFloTokens.destructive,
                    'Đổi điểm đến',
                    onDestination,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Đổi điểm đi và điểm đến',
              onPressed: onSwap,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              icon: loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(
                      Icons.swap_vert_rounded,
                      color: WayFloTokens.brandBlue,
                      size: 20,
                    ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _endpoint(
    String text,
    IconData icon,
    Color color,
    String tooltip,
    VoidCallback? onTap,
  ) => Tooltip(
    message: tooltip,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WayFloTypography.button,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

double outdoorPreviewPanelHeight(BuildContext context, double available) =>
    (242 +
            MediaQuery.paddingOf(context).bottom +
            (MediaQuery.textScalerOf(context).scale(14) / 14 - 1) * 80)
        .clamp(0, available * .46);

/// White navigation dock; stop remains reachable even with large text.
class OutdoorRoutePanel extends StatelessWidget {
  const OutdoorRoutePanel({
    super.key,
    required this.destination,
    required this.distance,
    required this.duration,
    required this.onStop,
    this.onStart,
    this.preview = false,
    this.loading = false,
    this.rerouting = false,
    this.status,
    this.remaining = false,
    this.arrival,
    this.destinationImageUrl,
    this.startLabel = 'Bắt đầu',
  });
  final String destination, distance, duration;
  final VoidCallback onStop;
  final VoidCallback? onStart;
  final bool rerouting, remaining, preview, loading;
  final String? status;
  final String? arrival;
  final String? destinationImageUrl;
  final String startLabel;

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
            final isPreview = preview || onStart != null;
            final action = Tooltip(
              message: !isPreview ? 'Dừng chỉ đường' : startLabel,
              child: Semantics(
                label: !isPreview ? 'Dừng chỉ đường' : startLabel,
                button: true,
                excludeSemantics: true,
                child: !isPreview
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
                        onPressed: loading ? null : onStart,
                        icon: const Icon(Icons.navigation_rounded, size: 20),
                        label: Text(startLabel),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(132, 56),
                          backgroundColor: WayFloTokens.brandBlue,
                          foregroundColor: WayFloTokens.textInverse,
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
            if (isPreview) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              width: 32,
                              height: 4,
                              decoration: const BoxDecoration(
                                color: WayFloTokens.separatorOpaque,
                                borderRadius: WayFloTokens.radiusControl,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 16,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                loading ? 'Đang tìm đường…' : duration,
                                style: WayFloTypography.largeTitle.copyWith(
                                  color: WayFloTokens.ink,
                                ),
                              ),
                              if (!loading)
                                Text(
                                  distance,
                                  style: WayFloTypography.body.copyWith(
                                    color: WayFloTokens.textMuted,
                                  ),
                                ),
                            ],
                          ),
                          const Divider(
                            height: 24,
                            color: WayFloTokens.borderSubtle,
                          ),
                          Row(
                            children: [
                              ClipRRect(
                                borderRadius: WayFloTokens.radiusControl,
                                child: SizedBox(
                                  width: 72,
                                  height: 60,
                                  child: destinationImageUrl?.isNotEmpty == true
                                      ? WayFloNetworkImage(
                                          destinationImageUrl!,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) =>
                                              const _RouteBuildingPlaceholder(),
                                        )
                                      : const _RouteBuildingPlaceholder(),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Icon(
                                          Icons.location_on_rounded,
                                          size: 20,
                                          color: WayFloTokens.destructive,
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            destination,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: WayFloTypography.headline,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Điểm đến của bạn',
                                      style: WayFloTypography.subheadline
                                          .copyWith(
                                            color: WayFloTokens.textMuted,
                                          ),
                                    ),
                                  ],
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

class _RouteBuildingPlaceholder extends StatelessWidget {
  const _RouteBuildingPlaceholder();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: WayFloTokens.accentOverlay,
    child: Center(
      child: Icon(
        Icons.apartment_rounded,
        color: WayFloTokens.brandBlue,
        size: 32,
      ),
    ),
  );
}
