import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/map_poi_identity.dart';
import 'package:wayflo_mobile/core/errors/route_notice.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/nav_theme.dart';

/// The approved origin/destination header; changes reuse the existing setup flow.
class RouteTripSummary extends StatelessWidget {
  const RouteTripSummary({
    super.key,
    required this.controller,
    required this.onChange,
  });
  final RouteController controller;
  final VoidCallback onChange;
  @override
  Widget build(BuildContext context) =>
      MediaQuery.sizeOf(context).height < 740 ||
          MediaQuery.textScalerOf(context).scale(14) > 18
      ? Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextButton.icon(
            onPressed: onChange,
            icon: const Icon(Icons.edit_location_alt_outlined),
            label: Text(
              '${controller.start?.title ?? ''} → ${controller.destination.name}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        )
      : Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Material(
                color: Colors.white,
                borderRadius: MapGeometry.card,
                child: InkWell(
                  onTap: onChange,
                  borderRadius: MapGeometry.card,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              _point(
                                Icons.trip_origin,
                                NavColors.green,
                                'Điểm bắt đầu',
                                controller.start?.title ??
                                    controller.result?.from ??
                                    '',
                              ),
                              const Divider(height: 16),
                              _point(
                                Icons.location_on,
                                NavColors.blue,
                                'Điểm đến',
                                controller.destination.name,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Đổi điểm bắt đầu',
                          onPressed: onChange,
                          icon: const Icon(
                            Icons.edit_outlined,
                            color: NavColors.blue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final mode in RouteMode.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: TextButton.icon(
                          onPressed: () {
                            controller.setMode(mode);
                            onChange();
                          },
                          style: TextButton.styleFrom(
                            backgroundColor: mode == controller.mode
                                ? NavColors.blue
                                : Colors.white,
                            foregroundColor: mode == controller.mode
                                ? Colors.white
                                : NavColors.muted,
                          ),
                          icon: Icon(switch (mode) {
                            RouteMode.fastest => Icons.directions_walk,
                            RouteMode.accessible => Icons.accessible,
                            RouteMode.fewestTransfers => Icons.stairs_outlined,
                          }, size: 20),
                          label: Text(
                            mode == RouteMode.accessible
                                ? 'Dễ tiếp cận'
                                : mode.label,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
  Widget _point(IconData icon, Color color, String label, String value) => Row(
    children: [
      Icon(icon, color: color, size: 22),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const MapText.caption(color: NavColors.muted)),
            Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const MapText.button(color: NavColors.ink),
            ),
          ],
        ),
      ),
    ],
  );
}

/// The route found, before the visitor sets off.
class RouteOverviewPanel extends StatefulWidget {
  const RouteOverviewPanel({
    super.key,
    required this.route,
    required this.floorTitles,
    required this.shownFloorId,
    required this.onFloor,
    required this.onStart,
    required this.onChange,
    required this.onClose,
    this.initiallyExpanded = false,
  });

  final RouteResult route;

  final Map<String, String> floorTitles;
  final String? shownFloorId;
  final ValueChanged<String> onFloor;
  final VoidCallback onStart;
  final VoidCallback onChange;
  final VoidCallback onClose;
  final bool initiallyExpanded;

  @override
  State<RouteOverviewPanel> createState() => _RouteOverviewPanelState();
}

class _RouteOverviewPanelState extends State<RouteOverviewPanel> {
  bool _expanded = false;
  double _drag = 0;
  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Bảng lộ trình',
    onIncrease: () => setState(() => _expanded = true),
    onDecrease: () => setState(() => _expanded = false),
    child: GestureDetector(
      key: const ValueKey('route-sheet-gesture'),
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: (_) => _drag = 0,
      onVerticalDragUpdate: (details) => _drag += details.delta.dy,
      onVerticalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;
        if (_drag.abs() > 28 || velocity.abs() > 250) {
          setState(
            () => _expanded = velocity.abs() > 250 ? velocity < 0 : _drag < 0,
          );
        }
      },
      child: AnimatedSize(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        alignment: Alignment.bottomCenter,
        child: _expanded
            ? _RouteOverviewDetails(
                route: widget.route,
                floorTitles: widget.floorTitles,
                shownFloorId: widget.shownFloorId,
                onFloor: widget.onFloor,
                onStart: widget.onStart,
                onChange: widget.onChange,
                onClose: widget.onClose,
              )
            : NavPanel(
                maxHeight: 188,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Flexible(
                      child: SingleChildScrollView(
                        physics: const NeverScrollableScrollPhysics(),
                        child: InkWell(
                          key: const ValueKey('route-sheet-expand'),
                          onTap: () => setState(() => _expanded = true),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${widget.route.distanceLabel} · ${widget.route.durationLabel}',
                                  style: const MapText.pageTitle(
                                    color: NavColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${widget.route.transitions.length} lần đổi tầng · Chi tiết',
                                  style: const MapText.caption(
                                    color: NavColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: widget.onStart,
                      child: const Text('Bắt đầu'),
                    ),
                  ],
                ),
              ),
      ),
    ),
  );
}

class _RouteOverviewDetails extends StatelessWidget {
  const _RouteOverviewDetails({
    required this.route,
    required this.floorTitles,
    required this.shownFloorId,
    required this.onFloor,
    required this.onStart,
    required this.onChange,
    required this.onClose,
  });

  final RouteResult route;
  final Map<String, String> floorTitles;
  final String? shownFloorId;
  final ValueChanged<String> onFloor;
  final VoidCallback onStart;
  final VoidCallback onChange;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => NavPanel(
    maxHeight: MediaQuery.sizeOf(context).height < 740 ? 340 : 380,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${route.distanceLabel} · ${route.durationLabel}',
                        style: const MapText.pageTitle(color: NavColors.ink),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Đóng lộ trình',
                      onPressed: onClose,
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                Text(
                  '${route.from} → ${route.to}',
                  style: const MapText.caption(color: NavColors.muted),
                ),
                if (route.transitions.isNotEmpty)
                  Text(
                    '· ${route.transitions.length} lần đổi tầng',
                    style: const MapText.caption(color: NavColors.muted),
                  ),
                if (route.notices.isNotEmpty)
                  RouteNoticeBanner(notices: route.notices),
                if (route.endsBeside)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Bản vẽ không có lối vào địa điểm này, đường dẫn tới ngay bên cạnh.',
                      style: MapText.caption(color: NavColors.muted),
                    ),
                  ),
                if (route.floorIds.length > 1)
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final id in route.floorIds)
                        ChoiceChip(
                          label: Text(floorTitles[id] ?? 'Tầng'),
                          selected: id == shownFloorId,
                          onSelected: (_) => onFloor(id),
                          showCheckmark: false,
                        ),
                    ],
                  ),
                const SizedBox(height: 8),
                for (var index = 0; index < route.steps.length; index++) ...[
                  _StepRow(step: route.steps[index]),
                  if (index < route.steps.length - 1)
                    Padding(
                      padding: const EdgeInsets.only(left: 21),
                      child: Container(
                        width: 2,
                        height: 14,
                        color: NavColors.line,
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            TextButton(onPressed: onChange, child: const Text('Thay đổi')),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.icon(
                onPressed: onStart,
                icon: const Icon(Icons.navigation_rounded, size: 20),
                label: const Text('Bắt đầu', style: MapText.button()),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.step});

  final RouteStep step;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        NavBadge(stepIcon(step), size: 44),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            step.text,
            style: const MapText.body(color: NavColors.ink),
          ),
        ),
      ],
    );
  }
}

/// The next instruction stays above the map, not buried in the bottom sheet.
class RouteInstructionBanner extends StatelessWidget {
  const RouteInstructionBanner({super.key, required this.controller});
  final RouteController controller;
  @override
  Widget build(BuildContext context) {
    final step = controller.currentStep;
    if (step == null) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        padding: const EdgeInsets.all(16),
        decoration: MapGeometry.surface(),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .25,
        ),
        child: SingleChildScrollView(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(stepIcon(step), color: NavColors.blue, size: 40),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bước ${controller.stepIndex + 1}/${controller.stepCount}',
                      style: const MapText.caption(color: NavColors.muted),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      step.text,
                      style: const MapText.pageTitle(color: NavColors.ink),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Following the route step by step; with no indoor positioning the visitor moves on themselves.
class RouteGuidancePanel extends StatelessWidget {
  const RouteGuidancePanel({
    super.key,
    required this.controller,
    required this.floorTitle,
    required this.onClose,
    this.showInstruction = true,
  });

  final RouteController controller;
  final String floorTitle;
  final VoidCallback onClose;
  final bool showInstruction;

  @override
  Widget build(BuildContext context) {
    final step = controller.currentStep;
    final index = controller.stepIndex;
    final count = controller.stepCount;
    if (step == null) return const SizedBox.shrink();
    final last = controller.onLastStep;
    return NavPanel(
      maxHeight: showInstruction ? 380 : 290,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!showInstruction) ...[
                    Row(
                      children: [
                        MapPoiIdentity(
                          name: controller.destination.name,
                          size: 48,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            controller.destination.name,
                            style: const MapText.cardTitle(
                              color: NavColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                  ],
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Bước ${index + 1}/$count${floorTitle.isEmpty ? '' : ' · $floorTitle'}',
                        style: const MapText.caption(color: NavColors.muted),
                      ),
                      TextButton(
                        onPressed: controller.backToOverview,
                        child: const Text('Xem cả lộ trình'),
                      ),
                      if (showInstruction)
                        IconButton(
                          tooltip: 'Dừng chỉ đường',
                          onPressed: onClose,
                          icon: const Icon(
                            Icons.close_rounded,
                            color: NavColors.muted,
                          ),
                        ),
                    ],
                  ),
                  LinearProgressIndicator(
                    value: (index + 1) / count,
                    minHeight: 4,
                    borderRadius: MapGeometry.control,
                    backgroundColor: NavColors.line,
                    color: NavColors.blue,
                  ),
                  const SizedBox(height: 12),
                  if (showInstruction)
                    Row(
                      children: [
                        NavBadge(stepIcon(step), size: 48),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            step.text,
                            style: const MapText.pageTitle(
                              color: NavColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              if (index > 0) ...[
                OutlinedButton(
                  onPressed: controller.previous,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    foregroundColor: NavColors.blue,
                    side: const BorderSide(color: NavColors.line),
                    shape: const RoundedRectangleBorder(
                      borderRadius: MapGeometry.control,
                    ),
                  ),
                  child: const Text('Trước'),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: FilledButton(
                  onPressed: controller.next,
                  style: FilledButton.styleFrom(
                    backgroundColor: NavColors.blue,
                    minimumSize: const Size.fromHeight(48),
                    shape: const RoundedRectangleBorder(
                      borderRadius: MapGeometry.control,
                    ),
                  ),
                  child: Text(
                    last ? 'Đã đến nơi' : 'Bước tiếp theo',
                    style: const MapText.button(),
                  ),
                ),
              ),
            ],
          ),
          if (!showInstruction) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onClose,
                style: OutlinedButton.styleFrom(
                  foregroundColor: NavColors.red,
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const Text('Dừng chỉ đường'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class RouteArrivalPanel extends StatelessWidget {
  const RouteArrivalPanel({
    super.key,
    required this.destination,
    required this.endsBeside,
    required this.onDone,
    required this.onReview,
    this.next,
  });

  final String destination;
  final bool endsBeside;
  final VoidCallback onDone;
  final VoidCallback onReview;
  final Widget? next;

  @override
  Widget build(BuildContext context) {
    return NavPanel(
      maxHeight: next == null ? 280 : 460,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const NavBadge(
                    Icons.check_circle_rounded,
                    color: NavColors.blue,
                    size: 76,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    endsBeside
                        ? 'Bạn đã đến gần $destination'
                        : 'Bạn đã đến $destination',
                    textAlign: TextAlign.center,
                    style: const MapText.pageTitle(color: NavColors.ink),
                  ),
                  if (endsBeside)
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                        'Bản vẽ không có lối vào, địa điểm ở ngay bên cạnh.',
                        textAlign: TextAlign.center,
                        style: MapText.caption(color: NavColors.muted),
                      ),
                    ),
                  if (next != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: next,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              OutlinedButton(
                onPressed: onReview,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 46),
                  foregroundColor: NavColors.blue,
                  side: const BorderSide(color: NavColors.line),
                  shape: const RoundedRectangleBorder(
                    borderRadius: MapGeometry.control,
                  ),
                ),
                child: const Text('Xem lại'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: onDone,
                  style: FilledButton.styleFrom(
                    backgroundColor: NavColors.blue,
                    minimumSize: const Size.fromHeight(46),
                    shape: const RoundedRectangleBorder(
                      borderRadius: MapGeometry.control,
                    ),
                  ),
                  child: const Text('Xong', style: MapText.button()),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "Thang máy đang bảo trì, dự kiến mở lại lúc 15:30. Đường đi vòng thêm 20 m."
class RouteNoticeBanner extends StatelessWidget {
  const RouteNoticeBanner({super.key, required this.notices});

  final List<RouteNotice> notices;

  @override
  Widget build(BuildContext context) {
    if (notices.isEmpty) return const SizedBox.shrink();
    final extra = notices.first.detourExtraM;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: NavColors.amber.withValues(alpha: 0.14),
        borderRadius: MapGeometry.control,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.alt_route_rounded, size: 18, color: NavColors.amber),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              [
                for (final notice in notices) notice.sentence,
                if (extra >= 1) 'Đường đi vòng thêm ${extra.round()} m.',
              ].join(' '),
              style: const MapText.caption(color: NavColors.ink),
            ),
          ),
        ],
      ),
    );
  }
}
