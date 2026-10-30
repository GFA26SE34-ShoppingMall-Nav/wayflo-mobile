import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/indoor_place_labels.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_sky_background.dart';
import 'package:wayflo_mobile/core/widgets/map_flow_ui.dart';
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

  Future<void> _choose(BuildContext context, StartPointSource source) async {
    if (!source.available) {
      AppTopNotification.showInfo(
        context,
        source.unavailableMessage ?? 'Chưa dùng được.',
      );
      return;
    }
    final point = await source.pick(context);
    if (point != null) controller.setStart(point);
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
          child: BuildingSkyBackground(
            child: Scaffold(
              backgroundColor: Colors.transparent,
              appBar: MapFlowAppBar(
                title: 'Thiết lập lộ trình',
                backgroundColor: Colors.transparent,
                subtitle: journeyTitle == null
                    ? controller.destination.name
                    : '$journeyTitle · ${controller.destination.name}',
                height: MapFlowAppBar.heightFor(context),
                onBack: () => Navigator.maybePop(context),
              ),
              body: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: MapGeometry.control,
                      border: Border.all(color: NavColors.line),
                    ),
                    child: Column(
                      children: [
                        _PlaceCard(
                          icon: Icons.trip_origin_rounded,
                          color: const Color(0xFF34A853),
                          caption: 'Điểm xuất phát',
                          onTap: loading || poiSource == null
                              ? null
                              : () => _choose(context, poiSource),
                          title: start?.title ?? 'Chọn điểm bắt đầu',
                          subtitle: start?.subtitle,
                          trailing: start == null
                              ? (qrSource == null
                                    ? null
                                    : IconButton(
                                        tooltip: 'Quét mã QR',
                                        onPressed: loading
                                            ? null
                                            : () => _choose(context, qrSource),
                                        icon: const Icon(
                                          Icons.qr_code_scanner_rounded,
                                          size: 22,
                                          color: NavColors.blue,
                                        ),
                                      ))
                              : TextButton(
                                  onPressed: loading
                                      ? null
                                      : () => controller.setStart(null),
                                  child: const Text('Đổi'),
                                ),
                        ),
                        const Divider(height: 1, indent: 64, endIndent: 16),
                        _PlaceCard(
                          icon: Icons.location_on_outlined,
                          color: NavColors.blue,
                          caption: 'Điểm đến',
                          title: controller.destination.name,
                          subtitle: indoorFloorLabel(
                            controller.destination.floorTitle,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const _Caption('Chọn điểm đi'),
                  for (final source in sources)
                    _SourceTile(
                      source: source,
                      onTap: loading ? null : () => _choose(context, source),
                    ),
                  const SizedBox(height: 20),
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
                                  for (final tile in tiles)
                                    Expanded(child: tile),
                                ],
                              ),
                            );
                    },
                  ),
                  const SizedBox(height: 12),
                  Text(
                    controller.mode.hint,
                    style: const MapText.caption(color: NavColors.muted),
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
                                  style: const MapText.body(
                                    color: NavColors.red,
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
                                  color: Colors.white,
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
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final Color color;
  final String caption;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: MapGeometry.control,
      child: Container(
        padding: const EdgeInsets.all(WfDashSpace.cardPadding),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: MapGeometry.control,
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 12),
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
            ?trailing,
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
      child: InkWell(
        onTap: onTap,
        borderRadius: MapGeometry.control,
        child: Opacity(
          opacity: available ? 1 : 0.6,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: MapGeometry.control,
              border: Border.all(color: WfDashColors.cardBorder),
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
        child: Material(
          color: selected ? NavColors.tint : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: selected ? NavColors.blue : NavColors.line),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
              child: Column(
                children: [
                  Icon(
                    switch (mode) {
                      RouteMode.fastest => Icons.timer_outlined,
                      RouteMode.accessible => Icons.accessible_rounded,
                      RouteMode.fewestTransfers => Icons.elevator_outlined,
                    },
                    color: NavColors.blue,
                    size: 22,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    mode.label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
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
