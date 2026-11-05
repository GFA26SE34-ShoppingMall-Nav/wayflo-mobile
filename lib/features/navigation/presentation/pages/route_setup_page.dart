import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/indoor_place_labels.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/core/widgets/liquid_glass_surface.dart';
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
    final point = source is PoiStartSource
        ? await PoiStartSource(
            pois: source.pois,
            floors: source.floors,
            pickerTitle: destination ? 'Chọn điểm đến' : 'Chọn điểm đi',
            excludePoiId: destination
                ? (startEndpoint is PoiEndpoint ? startEndpoint.poiId : null)
                : controller.destination.poiId,
          ).pick(context)
        : await source.pick(context);
    if (point == null || !context.mounted) return;
    if (destination) {
      controller.setDestination(point);
    } else {
      controller.setStart(point);
    }
  }

  Future<void> _search(BuildContext context) async {
    if (await controller.findRoute() && context.mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final loading = controller.status == RouteStatus.loading;
        final start = controller.start;
        final poiSource = sources.whereType<PoiStartSource>().firstOrNull;
        final qrSource = sources.whereType<QrStartSource>().firstOrNull;
        return MapExperienceTheme(
          child: Scaffold(
            backgroundColor: WayFloTokens.bgPrimary,
            appBar: AppBar(
              backgroundColor: WayFloTokens.bgPrimary,
              surfaceTintColor: WayFloTokens.transparent,
              elevation: 0,
              toolbarHeight: 72,
              leading: IconButton(
                tooltip: 'Quay lại',
                onPressed: () => Navigator.maybePop(context),
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: NavColors.ink,
                ),
              ),
              titleSpacing: 4,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Thiết lập lộ trình',
                    style: TextStyle(
                      fontSize: WayFloTypography.sectionTitleSize,
                      fontWeight: WayFloTypography.extraBold,
                      color: WayFloTokens.ink,
                    ),
                  ),
                  Text(
                    journeyTitle == null
                        ? controller.destination.name
                        : '$journeyTitle · ${controller.destination.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: WayFloTypography.compactBodySize,
                      color: NavColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              children: [
                Stack(
                  children: [
                    Positioned(
                      left: 25,
                      top: 38,
                      bottom: 38,
                      child: Container(
                        width: 3,
                        color: WayFloTokens.selectedFill,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 52),
                      child: Column(
                        children: [
                          _PlaceCard(
                            icon: Icons.trip_origin_rounded,
                            color: WayFloTokens.successText,
                            caption: 'Điểm xuất phát',
                            onTap: loading || poiSource == null
                                ? null
                                : () => _choose(context, poiSource),
                            title: start?.title ?? 'Chọn điểm bắt đầu',
                            subtitle: indoorFloorLabel(start?.subtitle),
                          ),
                          const Divider(height: 10, indent: 48, endIndent: 58),
                          _PlaceCard(
                            icon: Icons.location_on_outlined,
                            color: NavColors.blue,
                            caption: 'Điểm đến',
                            onTap: loading || poiSource == null
                                ? null
                                : () => _choose(
                                    context,
                                    poiSource,
                                    destination: true,
                                  ),
                            title: [
                              controller.destination.name,
                              indoorFloorLabel(
                                controller.destination.floorTitle,
                              ),
                            ].where((label) => label.isNotEmpty).join(' · '),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      right: 0,
                      top: 34,
                      child: LiquidGlassSurface(
                        borderRadius: BorderRadius.circular(18),
                        child: IconButton(
                          tooltip: 'Đổi chiều lộ trình',
                          onPressed: controller.canSearch
                              ? controller.swapEndpoints
                              : null,
                          icon: const Icon(
                            Icons.swap_vert_rounded,
                            color: NavColors.blue,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Divider(color: NavColors.line),
                const SizedBox(height: 10),
                const _Caption('Điểm bắt đầu'),
                for (final source in [
                  ?qrSource,
                  ?poiSource,
                  ...sources.where((s) => s != qrSource && s != poiSource),
                ])
                  _SourceTile(
                    source: source,
                    onTap: loading ? null : () => _choose(context, source),
                  ),
                const SizedBox(height: 8),
                const Divider(color: NavColors.line),
                const SizedBox(height: 10),
                const _Caption('Cách di chuyển'),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final stacked =
                        constraints.maxWidth < 340 ||
                        MediaQuery.textScalerOf(context).scale(14) > 20;
                    final tiles = [
                      for (final mode in RouteMode.values)
                        _ModeTile(
                          mode: mode,
                          selected: mode == controller.mode,
                          onTap: loading
                              ? null
                              : () => controller.setMode(mode),
                        ),
                    ];
                    return stacked
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: tiles,
                          )
                        : IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (final tile in tiles) Expanded(child: tile),
                              ],
                            ),
                          );
                  },
                ),
              ],
            ),
            bottomNavigationBar: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (start == null)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 10),
                        child: Text(
                          'Chọn điểm xuất phát để tiếp tục',
                          style: MapText.caption(color: NavColors.muted),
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
                              color: NavColors.red,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                controller.errorMessage ??
                                    'Không thể tìm đường.',
                                style: const MapText.body(color: NavColors.red),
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
                        backgroundColor: NavColors.blue,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: MapGeometry.control,
                        ),
                      ),
                      child: loading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: WayFloTokens.bgPrimary,
                              ),
                            )
                          : Text(
                              controller.status == RouteStatus.error
                                  ? 'Thử lại'
                                  : 'Xem lộ trình',
                              style: const MapText.button(),
                            ),
                    ),
                  ],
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
      child: Text(text, style: const MapText.cardTitle(color: NavColors.ink)),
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
      borderRadius: MapGeometry.control,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: WayFloTokens.transparent,
          borderRadius: MapGeometry.control,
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
                    style: const MapText.caption(color: NavColors.muted),
                  ),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const MapText.button(color: NavColors.ink),
                  ),
                  if (subtitle case final text? when text.isNotEmpty)
                    Text(
                      text,
                      style: const MapText.caption(color: NavColors.muted),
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
      child: LiquidGlassSurface(
        borderRadius: BorderRadius.circular(20),
        blurSigma: 18,
        child: InkWell(
          onTap: onTap,
          borderRadius: MapGeometry.control,
          child: Opacity(
            opacity: available ? 1 : 0.6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: WayFloTokens.transparent,
                borderRadius: MapGeometry.control,
                border: Border.all(
                  color: WfDashColors.cardBorder.withValues(alpha: .5),
                ),
              ),
              child: Row(
                children: [
                  Icon(source.icon, size: 22, color: NavColors.blue),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          source.label,
                          style: const MapText.button(color: NavColors.ink),
                        ),
                        Text(
                          source.hint,
                          style: const MapText.caption(color: NavColors.muted),
                        ),
                      ],
                    ),
                  ),
                  if (available)
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: NavColors.muted,
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: NavColors.tint,
                        borderRadius: MapGeometry.control,
                      ),
                      child: const Text(
                        'Sắp có',
                        style: MapText.caption(color: NavColors.blue),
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
    required this.onTap,
  });

  final RouteMode mode;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: LiquidGlassSurface(
          borderRadius: BorderRadius.circular(18),
          tint: selected ? WayFloTokens.successFill : null,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: selected ? NavColors.blue : WayFloTokens.transparent,
                  width: 1.5,
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    switch (mode) {
                      RouteMode.fastest => Icons.timer_outlined,
                      RouteMode.accessible => Icons.accessible_rounded,
                      RouteMode.fewestTransfers => Icons.elevator_outlined,
                    },
                    color: NavColors.blue,
                    size: 26,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    mode.label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: WayFloTypography.compactBodySize,
                      fontWeight: WayFloTypography.semibold,
                      color: selected ? NavColors.blue : NavColors.ink,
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
