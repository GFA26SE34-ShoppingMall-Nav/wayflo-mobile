import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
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
                maxHeight: 136,
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        key: const ValueKey('route-sheet-expand'),
                        borderRadius: WfDashRadius.all,
                        onTap: () => setState(() => _expanded = true),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.route.durationLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const WfDashTextStyle.pageTitle(
                                  color: NavColors.blue,
                                ),
                              ),
                              Text(
                                '(${widget.route.distanceLabel}) · Chi tiết',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const WfDashTextStyle.caption(
                                  color: NavColors.muted,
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
                        shape: const RoundedRectangleBorder(
                          borderRadius: WfDashRadius.all,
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
                  style: const WfDashTextStyle.pageTitle(color: NavColors.ink),
                ),
              ),
              IconButton(
                tooltip: 'Đóng lộ trình',
                onPressed: onClose,
                visualDensity: VisualDensity.standard,
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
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
                style: const WfDashTextStyle.pageTitle(color: NavColors.blue),
              ),
              Text(
                '(${route.distanceLabel})',
                style: const WfDashTextStyle.body(color: NavColors.muted),
              ),
              if (route.transitions.isNotEmpty)
                Text(
                  '· ${route.transitions.length} lần đổi tầng',
                  style: const WfDashTextStyle.body(color: NavColors.muted),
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
                      labelStyle: WfDashTextStyle.caption(
                        color: id == shownFloorId
                            ? Colors.white
                            : NavColors.ink,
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
                style: WfDashTextStyle.caption(color: NavColors.muted),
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
                  shape: const RoundedRectangleBorder(
                    borderRadius: WfDashRadius.all,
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
                    shape: const RoundedRectangleBorder(
                      borderRadius: WfDashRadius.all,
                    ),
                  ),
                  icon: const Icon(Icons.navigation_rounded, size: 20),
                  label: const Text('Bắt đầu', style: WfDashTextStyle.button()),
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
        NavBadge(stepIcon(step), size: 44),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            step.text,
            style: const WfDashTextStyle.body(color: NavColors.ink),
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
                          style: const WfDashTextStyle.button(
                            color: NavColors.muted,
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
                        visualDensity: VisualDensity.standard,
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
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
                    borderRadius: WfDashRadius.all,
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
                          style: const WfDashTextStyle.pageTitle(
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
                      borderRadius: WfDashRadius.all,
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
                      borderRadius: WfDashRadius.all,
                    ),
                  ),
                  child: Text(
                    last ? 'Đã đến nơi' : 'Tiếp',
                    style: const WfDashTextStyle.button(),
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
                    color: NavColors.blue,
                    size: 76,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    endsBeside
                        ? 'Bạn đã đến gần $destination'
                        : 'Bạn đã đến $destination',
                    textAlign: TextAlign.center,
                    style: const WfDashTextStyle.pageTitle(
                      color: NavColors.ink,
                    ),
                  ),
                  if (endsBeside)
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                        'Bản vẽ không có lối vào, địa điểm ở ngay bên cạnh.',
                        textAlign: TextAlign.center,
                        style: WfDashTextStyle.caption(color: NavColors.muted),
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
                    borderRadius: WfDashRadius.all,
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
                      borderRadius: WfDashRadius.all,
                    ),
                  ),
                  child: const Text('Xong', style: WfDashTextStyle.button()),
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
        borderRadius: WfDashRadius.all,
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
              style: const WfDashTextStyle.caption(color: NavColors.ink),
            ),
          ),
        ],
      ),
    );
  }
}
