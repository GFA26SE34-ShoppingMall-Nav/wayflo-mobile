import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/errors/route_notice.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/nav_theme.dart';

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
  });

  final RouteResult route;

  final Map<String, String> floorTitles;
  final String? shownFloorId;
  final ValueChanged<String> onFloor;
  final VoidCallback onStart;
  final VoidCallback onChange;
  final VoidCallback onClose;

  @override
  State<RouteOverviewPanel> createState() => _RouteOverviewPanelState();
}

class _RouteOverviewPanelState extends State<RouteOverviewPanel> {
  bool _expanded = false;
  double _drag = 0;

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
                maxHeight: 126,
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        key: const ValueKey('route-sheet-expand'),
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => setState(() => _expanded = true),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.route.durationLabel,
                                style: const TextStyle(
                                  color: NavColors.blue,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                '(${widget.route.distanceLabel}) · Chi tiết',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: NavColors.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton.icon(
                      onPressed: widget.onStart,
                      style: FilledButton.styleFrom(
                        backgroundColor: NavColors.blue,
                        minimumSize: const Size(0, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.navigation_rounded, size: 18),
                      label: const Text('Bắt đầu'),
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
  Widget build(BuildContext context) {
    final floors = route.floorIds;
    return NavPanel(
      maxHeight: 440,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${route.from}  →  ${route.to}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: NavColors.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Đóng lộ trình',
                onPressed: onClose,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close_rounded, color: NavColors.muted),
              ),
            ],
          ),
          if (route.notices.isNotEmpty)
            RouteNoticeBanner(notices: route.notices),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(
                route.durationLabel,
                style: const TextStyle(
                  color: NavColors.blue,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                '(${route.distanceLabel})',
                style: const TextStyle(color: NavColors.muted, fontSize: 14),
              ),
              if (route.transitions.isNotEmpty)
                Text(
                  '· ${route.transitions.length} lần đổi tầng',
                  style: const TextStyle(color: NavColors.muted, fontSize: 13),
                ),
            ],
          ),
          if (floors.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(
                spacing: 8,
                children: [
                  for (final id in floors)
                    ChoiceChip(
                      label: Text(floorTitles[id] ?? 'Tầng'),
                      selected: id == shownFloorId,
                      onSelected: (_) => onFloor(id),
                      selectedColor: NavColors.blue,
                      showCheckmark: false,
                      labelStyle: TextStyle(
                        color: id == shownFloorId
                            ? Colors.white
                            : NavColors.ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                      side: const BorderSide(color: NavColors.line),
                      backgroundColor: NavColors.surface,
                    ),
                ],
              ),
            ),
          if (route.endsBeside)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Bản vẽ không có lối vào địa điểm này, đường dẫn tới ngay bên cạnh.',
                style: TextStyle(color: NavColors.muted, fontSize: 12),
              ),
            ),
          const SizedBox(height: 8),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: route.steps.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (context, index) =>
                  _StepRow(step: route.steps[index]),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              OutlinedButton(
                onPressed: onChange,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 46),
                  foregroundColor: NavColors.blue,
                  side: const BorderSide(color: NavColors.line),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Thay đổi'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  onPressed: onStart,
                  style: FilledButton.styleFrom(
                    backgroundColor: NavColors.blue,
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.navigation_rounded, size: 20),
                  label: const Text(
                    'Bắt đầu',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.step});

  final RouteStep step;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        NavBadge(stepIcon(step), size: 32),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            step.text,
            style: const TextStyle(
              color: NavColors.ink,
              fontSize: 13,
              height: 1.3,
            ),
          ),
        ),
      ],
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
  });

  final RouteController controller;
  final String floorTitle;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final step = controller.currentStep;
    final index = controller.stepIndex;
    final count = controller.stepCount;
    if (step == null) return const SizedBox.shrink();
    final last = controller.onLastStep;
    return NavPanel(
      maxHeight: 300,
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Bước ${index + 1}/$count${floorTitle.isEmpty ? '' : ' · $floorTitle'}',
                          style: const TextStyle(
                            color: NavColors.muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: controller.backToOverview,
                        child: const Text('Xem cả lộ trình'),
                      ),
                      IconButton(
                        tooltip: 'Dừng chỉ đường',
                        onPressed: onClose,
                        visualDensity: VisualDensity.compact,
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
                    borderRadius: BorderRadius.circular(2),
                    backgroundColor: NavColors.line,
                    color: NavColors.blue,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      NavBadge(stepIcon(step), size: 48),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          step.text,
                          style: const TextStyle(
                            color: NavColors.ink,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            height: 1.3,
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
                    minimumSize: const Size(0, 46),
                    foregroundColor: NavColors.blue,
                    side: const BorderSide(color: NavColors.line),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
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
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    last ? 'Đã đến nơi' : 'Tiếp',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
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
                    color: NavColors.green,
                    size: 56,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    endsBeside
                        ? 'Bạn đã đến gần $destination'
                        : 'Bạn đã đến $destination',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: NavColors.ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (endsBeside)
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                        'Bản vẽ không có lối vào, địa điểm ở ngay bên cạnh.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: NavColors.muted, fontSize: 12),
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
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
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
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Xong',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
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
        borderRadius: BorderRadius.circular(10),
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
              style: const TextStyle(color: NavColors.ink, fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }
}
