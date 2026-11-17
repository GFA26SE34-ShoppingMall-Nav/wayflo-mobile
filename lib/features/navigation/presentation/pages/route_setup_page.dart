import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/core/widgets/continuous_page_background.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/indoor_place_labels.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
import 'package:wayflo_mobile/features/navigation/presentation/start_point_source.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/nav_theme.dart';

/// Where to start from and how to go. Pops with true once a route is found.
class RouteSetupPage extends StatelessWidget {
  const RouteSetupPage({
    super.key,
    required this.controller,
    required this.sources,
    this.journeyTitle,
  });

  final RouteController controller;
  final List<StartPointSource> sources;
  final String? journeyTitle;

  Future<void> _choose(
    BuildContext context,
    StartPointSource source, {
    bool destination = false,
  }) async {
    if (!source.available) {
      AppTopNotification.showInfo(
        context,
        source.unavailableMessage ?? 'Chưa dùng được.',
      );
      return;
    }
    final startEndpoint = controller.start?.endpoint;
    final picker = source is PoiStartSource
        ? PoiStartSource(
            pois: source.pois,
            floors: source.floors,
            loadLogo: source.loadLogo,
            pickerTitle: destination ? 'Chọn điểm đến' : 'Chọn điểm đi',
            excludePoiId: destination
                ? (startEndpoint is PoiEndpoint ? startEndpoint.poiId : null)
                : controller.destination.poiId,
          )
        : source;
    final point = await picker.pick(context);
    if (point == null || !context.mounted) return;
    if (destination) {
      controller.setDestination(point);
    } else {
      controller.setStart(point);
    }
  }

  void _search(BuildContext context) {
    if (!controller.canSearch) return;
    // The map owns calculation and its loading/error states.
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final loading = controller.status == RouteStatus.loading;
        final start = controller.start;
        final compact =
            MediaQuery.sizeOf(context).width < 360 ||
            MediaQuery.textScalerOf(context).scale(16) > 22;
        final poiSource = sources.whereType<PoiStartSource>().firstOrNull;
        final qrSource = sources.whereType<QrStartSource>().firstOrNull;
        return DashVisitorTheme(
          child: ContinuousPageBackground(
            force: true,
            child: Scaffold(
              backgroundColor: WayFloTokens.transparent,
              appBar: AppBar(
                backgroundColor: WayFloTokens.transparent,
                surfaceTintColor: WayFloTokens.transparent,
                elevation: 0,
                toolbarHeight:
                    (MediaQuery.textScalerOf(context).scale(34) +
                            MediaQuery.textScalerOf(context).scale(22) +
                            WayFloTokens.space16)
                        .clamp(88, double.infinity),
                leading: AppBackButton(
                  tooltip: 'Quay lại',
                  onPressed: () => Navigator.maybePop(context),
                ),
                titleSpacing: WayFloTokens.space8,
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Thiết lập lộ trình',
                      style: WayFloTypography.title1,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      journeyTitle == null
                          ? controller.destination.name
                          : '$journeyTitle · ${controller.destination.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WayFloTypography.body.copyWith(
                        color: WayFloTokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              body: SafeArea(
                top: false,
                bottom: false,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: [
                    Container(
                      decoration: const BoxDecoration(
                        color: WayFloTokens.glassSurface,
                        borderRadius: WayFloTokens.radiusCard,
                      ),
                      padding: const EdgeInsets.all(WayFloTokens.space12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: _PlaceCard(
                                        icon: Icons.trip_origin_rounded,
                                        color: WayFloTokens.success,
                                        caption: 'Điểm xuất phát',
                                        onTap: loading || poiSource == null
                                            ? null
                                            : () => _choose(context, poiSource),
                                        title:
                                            start?.title ?? 'Chọn điểm bắt đầu',
                                        subtitle: indoorFloorLabel(
                                          start?.subtitle,
                                        ),
                                      ),
                                    ),
                                    if (qrSource != null && !compact)
                                      TextButton(
                                        onPressed: loading
                                            ? null
                                            : () => _choose(context, qrSource),
                                        child: const Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.qr_code_scanner_rounded,
                                              size: 28,
                                            ),
                                            SizedBox(
                                              height: WayFloTokens.space4,
                                            ),
                                            Text(
                                              'Quét QR',
                                              style: WayFloTypography.caption,
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                                const Divider(
                                  height: WayFloTokens.space24,
                                  indent: WayFloTokens.minimumTouchTarget,
                                  color: WayFloTokens.separatorOpaque,
                                ),
                                _PlaceCard(
                                  icon: Icons.location_on_outlined,
                                  color: WayFloTokens.brandBlue,
                                  caption: 'Điểm đến',
                                  onTap: loading || poiSource == null
                                      ? null
                                      : () => _choose(
                                          context,
                                          poiSource,
                                          destination: true,
                                        ),
                                  title:
                                      [
                                            controller.destination.name,
                                            indoorFloorLabel(
                                              controller.destination.floorTitle,
                                            ),
                                          ]
                                          .where((label) => label.isNotEmpty)
                                          .join(' · '),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Đổi chiều lộ trình',
                            onPressed: controller.canSearch
                                ? controller.swapEndpoints
                                : null,
                            icon: const Icon(
                              Icons.swap_vert_rounded,
                              color: WayFloTokens.brandBlue,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (qrSource != null && compact)
                      TextButton.icon(
                        onPressed: loading
                            ? null
                            : () => _choose(context, qrSource),
                        icon: const Icon(Icons.qr_code_scanner_rounded),
                        label: const Text('Quét QR'),
                      ),
                    const SizedBox(height: WayFloTokens.space12),
                    const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: WayFloTokens.textSecondary,
                        ),
                        SizedBox(width: WayFloTokens.space12),
                        Expanded(
                          child: Text(
                            'Quét mã QR tại tòa nhà để xác định vị trí hiện tại làm điểm xuất phát.',
                            style: WayFloTypography.caption,
                          ),
                        ),
                      ],
                    ),
                    for (final source in sources.where(
                      (s) => s != qrSource && s != poiSource,
                    ))
                      _SourceTile(
                        source: source,
                        onTap: loading ? null : () => _choose(context, source),
                      ),
                    const SizedBox(height: WayFloTokens.space28),
                    const _Caption('Cách di chuyển'),
                    for (final mode in RouteMode.values)
                      _ModeTile(
                        mode: mode,
                        selected: mode == controller.mode,
                        available: controller.isModeAvailable(mode),
                        onTap: loading || !controller.isModeAvailable(mode)
                            ? null
                            : () => controller.setMode(mode),
                      ),
                  ],
                ),
              ),
              bottomNavigationBar: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (start == null)
                        Padding(
                          padding: EdgeInsets.only(bottom: 10),
                          child: Text(
                            'Chọn điểm xuất phát để tiếp tục',
                            style: WayFloTypography.caption.copyWith(
                              color: WayFloTokens.textSecondary,
                            ),
                          ),
                        ),
                      if (controller.status == RouteStatus.error)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                size: 18,
                                color: WayFloTokens.destructive,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  controller.errorMessage ??
                                      'Không thể tìm đường.',
                                  style: WayFloTypography.body.copyWith(
                                    color: WayFloTokens.destructive,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      FilledButton(
                        onPressed: controller.canSearch
                            ? () => _search(context)
                            : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: WayFloTokens.brandBlue,
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: WayFloTokens.radiusControl,
                          ),
                        ),
                        child: const Text(
                          'Xem lộ trình',
                          style: WayFloTypography.button,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Caption extends StatelessWidget {
  const _Caption(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: WayFloTypography.headline.copyWith(
          color: WayFloTokens.textPrimary,
        ),
      ),
    );
  }
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({
    required this.icon,
    required this.color,
    required this.caption,
    required this.title,
    this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final Color color;
  final String caption;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: WayFloTokens.radiusControl,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: WayFloTokens.transparent,
          borderRadius: WayFloTokens.radiusControl,
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    caption,
                    style: WayFloTypography.caption.copyWith(
                      color: WayFloTokens.textSecondary,
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(title, style: WayFloTypography.headline),
                      ),
                    ],
                  ),
                  if (subtitle case final text? when text.isNotEmpty)
                    Text(
                      text,
                      style: WayFloTypography.caption.copyWith(
                        color: WayFloTokens.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({required this.source, required this.onTap});

  final StartPointSource source;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final available = source.available;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: WayFloTokens.glassSurface,
        borderRadius: WayFloTokens.radiusCard,
        child: InkWell(
          onTap: onTap,
          borderRadius: WayFloTokens.radiusControl,
          child: Opacity(
            opacity: available ? 1 : 0.6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: WayFloTokens.transparent,
                borderRadius: WayFloTokens.radiusControl,
                border: Border.all(
                  color: WayFloTokens.borderSubtle.withValues(alpha: .5),
                ),
              ),
              child: Row(
                children: [
                  Icon(source.icon, size: 22, color: WayFloTokens.brandBlue),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          source.label,
                          style: WayFloTypography.button.copyWith(
                            color: WayFloTokens.textPrimary,
                          ),
                        ),
                        Text(
                          source.hint,
                          style: WayFloTypography.caption.copyWith(
                            color: WayFloTokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (available)
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: WayFloTokens.textSecondary,
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: WayFloTokens.selectedFill,
                        borderRadius: WayFloTokens.radiusControl,
                      ),
                      child: Text(
                        'Sắp có',
                        style: WayFloTypography.caption.copyWith(
                          color: WayFloTokens.brandBlue,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.mode,
    required this.selected,
    required this.available,
    required this.onTap,
  });
  final RouteMode mode;
  final bool selected;
  final bool available;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: WayFloTokens.space8),
    child: Semantics(
      selected: selected,
      enabled: available,
      inMutuallyExclusiveGroup: true,
      child: Opacity(
        opacity: available ? 1 : 0.45,
        child: Material(
          color: selected
              ? WayFloTokens.selectedFill
              : WayFloTokens.glassSurface,
          borderRadius: WayFloTokens.radiusControl,
          child: InkWell(
            onTap: onTap,
            borderRadius: WayFloTokens.radiusControl,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: WayFloTokens.space16,
                vertical: WayFloTokens.space16,
              ),
              child: Row(
                children: [
                  Icon(mode.icon, color: WayFloTokens.brandBlue, size: 28),
                  const SizedBox(width: WayFloTokens.space16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mode.label,
                          style: WayFloTypography.headline.copyWith(
                            color: selected
                                ? WayFloTokens.brandBlue
                                : WayFloTokens.textPrimary,
                          ),
                        ),
                        Text(
                          available ? mode.hint : 'Không có đường',
                          style: WayFloTypography.caption.copyWith(
                            color: WayFloTokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: WayFloTokens.space8),
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: selected
                        ? WayFloTokens.brandBlue
                        : WayFloTokens.controlBorder,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
