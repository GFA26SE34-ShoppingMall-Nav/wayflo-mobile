import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter/services.dart';
import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';
import 'package:flutter/material.dart';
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
    required this.onClose,
  });
  final RouteController controller;
  final VoidCallback onChange;
  final VoidCallback onClose;
  @override
  Widget build(BuildContext context) => Material(
    color: WayFloTokens.glassSurface,
    borderRadius: BorderRadius.circular(20),
    child: Row(
      children: [
        IconButton(
          tooltip: 'Đóng lộ trình',
          onPressed: onClose,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        Expanded(
          child: Text(
            '${controller.start?.title ?? controller.result?.from ?? ''} → ${controller.destination.name}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const MapText.button(color: NavColors.ink),
          ),
        ),
        IconButton(
          tooltip: 'Thay đổi lộ trình',
          onPressed: onChange,
          icon: const Icon(Icons.edit_outlined, color: NavColors.blue),
        ),
      ],
    ),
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
      // Switch immediately between the compact and detailed sheets. Animating
      // their height constrained the larger child to an in-between height and
      // could briefly overflow on narrow phones.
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
              maxHeight: 200,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      key: const ValueKey('route-sheet-expand'),
                      onTap: () => setState(() => _expanded = true),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Đến ${widget.route.to}',
                            style: const MapText.cardTitle(
                              color: NavColors.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${widget.route.durationLabel} · ${widget.route.distanceLabel}',
                            style: const MapText.body(color: NavColors.ink),
                          ),
                          if (widget.route.transitions.isNotEmpty)
                            Text(
                              '${widget.route.transitions.length} lần chuyển tầng',
                              style: const MapText.caption(
                                color: NavColors.muted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (widget.route.notices.isNotEmpty)
                      RouteNoticeBanner(notices: widget.route.notices),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        OutlinedButton(
                          onPressed: widget.onChange,
                          child: const Text('Sửa'),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: widget.onStart,
                            icon: const Icon(
                              Icons.play_arrow_rounded,
                              size: 20,
                            ),
                            label: const Text('Bắt đầu'),
                          ),
                        ),
                      ],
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
  const RouteInstructionBanner({
    super.key,
    required this.controller,
    this.onBack,
    this.journeyTitle,
  });
  final RouteController controller;
  final VoidCallback? onBack;
  final String? journeyTitle;
  @override
  Widget build(BuildContext context) {
    final step = controller.currentStep;
    if (step == null) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: MapGeometry.surface(radius: 20, floating: true),
        child: SingleChildScrollView(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (onBack != null) ...[
                IconButton(
                  tooltip: 'Quay lại',
                  onPressed: onBack,
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: NavColors.blue,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                ),
                const SizedBox(width: 4),
              ],
              Icon(stepIcon(step), color: NavColors.blue, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${journeyTitle == null ? '' : '$journeyTitle · '}Bước ${controller.stepIndex + 1}/${controller.stepCount}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const MapText.caption(color: NavColors.muted),
                    ),
                    if (step.kind == RouteStepKind.walk &&
                        step.distanceM != null)
                      Text(
                        '${step.distanceM!.round()} m',
                        style: const MapText.pageTitle(color: NavColors.ink),
                      ),
                    const SizedBox(height: 1),
                    Text(
                      step.kind == RouteStepKind.vertical
                          ? '${switch (step.rideType) {
                              'elevator' || 'lift' => 'Vào thang máy',
                              'escalator' => 'Vào thang cuốn',
                              _ => 'Đi cầu thang bộ',
                            }} · ${step.text}'
                          : step.text,
                      style: const MapText.cardTitle(color: NavColors.ink),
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

/// Indoor progress is confirmed by the visitor, never inferred from GPS.
class RouteGuidancePanel extends StatelessWidget {
  const RouteGuidancePanel({
    super.key,
    required this.controller,
    required this.floorTitle,
    required this.onClose,
    this.showInstruction = true,
    this.onRelocalize,
    this.journeyTitle,
  });
  final RouteController controller;
  final String floorTitle;
  final VoidCallback onClose;
  final bool showInstruction;
  final VoidCallback? onRelocalize;
  final String? journeyTitle;

  Future<void> _steps(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: WayFloTokens.bgTint,
    builder: (context) => SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .68,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Các chặng',
                    style: MapText.pageTitle(color: NavColors.ink),
                  ),
                ),
                IconButton(
                  tooltip: 'Đóng',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Text(
              controller.destination.name,
              style: const MapText.body(color: NavColors.ink),
            ),
            if (controller.result case final result?)
              Text(
                '${result.durationLabel} · ${result.distanceLabel}',
                style: const MapText.caption(color: NavColors.muted),
              ),
            if (showInstruction && onRelocalize != null)
              TextButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  onRelocalize!();
                },
                icon: const Icon(Icons.qr_code_scanner_rounded),
                label: Text(
                  controller.currentStep?.kind == RouteStepKind.vertical
                      ? 'Quét QR xác nhận'
                      : 'Xác định lại vị trí',
                ),
              ),
            const SizedBox(height: 16),
            for (var i = 0; i < (controller.result?.steps.length ?? 0); i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: i == controller.stepIndex
                      ? NavColors.tint
                      : WayFloTokens.bgPrimary,
                  borderRadius: BorderRadius.circular(14),
                  child: ListTile(
                    leading: Icon(
                      stepIcon(controller.result!.steps[i]),
                      color: NavColors.blue,
                      size: 24,
                    ),
                    title: Text(controller.result!.steps[i].text),
                    subtitle: Text('Bước ${i + 1}'),
                    selected: i == controller.stepIndex,
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final step = controller.currentStep;
    if (step == null) return const SizedBox.shrink();
    final vertical = step.kind == RouteStepKind.vertical;
    final distance = step.distanceM;
    final hasDistance =
        step.kind == RouteStepKind.walk &&
        distance != null &&
        distance.isFinite &&
        distance > 0;
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .42,
      ),
      decoration: BoxDecoration(
        color: showInstruction
            ? WayFloTokens.bgElevated
            : WayFloTokens.glassSurface,
        borderRadius: showInstruction
            ? WayFloTokens.radiusSheet
            : MapGeometry.sheet,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: showInstruction
              ? const EdgeInsets.fromLTRB(16, 12, 16, 20)
              : const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${journeyTitle == null ? '' : '$journeyTitle · '}Bước ${controller.stepIndex + 1}/${controller.stepCount}${floorTitle.isEmpty ? '' : ' · $floorTitle'}',
                      style: showInstruction
                          ? WayFloTypography.callout.copyWith(
                              color: WfDashColors.textSecondary,
                            )
                          : const MapText.caption(color: NavColors.muted),
                    ),
                  ),
                  Flexible(
                    child: TextButton(
                      onPressed: () => _steps(context),
                      style: showInstruction
                          ? TextButton.styleFrom(
                              foregroundColor: WayFloTokens.actionBlue,
                            )
                          : null,
                      child: const Text(
                        'Xem chặng',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
              if (showInstruction)
                Padding(
                  padding: const EdgeInsets.only(
                    top: WayFloTokens.space4,
                    bottom: WayFloTokens.space16,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        stepIcon(step),
                        color: WayFloTokens.brandBlue,
                        size: 40,
                      ),
                      const SizedBox(width: WayFloTokens.space12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (hasDistance)
                              Text(
                                '${distance.round()} m',
                                style: WayFloTypography.largeTitle.copyWith(
                                  color: WfDashColors.text,
                                ),
                              ),
                            Text(
                              step.text.trim().isNotEmpty
                                  ? step.text
                                  : 'Chưa có hướng dẫn cho chặng này',
                              style: WayFloTypography.headline.copyWith(
                                color: WfDashColors.text,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              else if (vertical)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    'Đã hoàn thành chuyển tầng?',
                    style: const MapText.cardTitle(color: NavColors.ink),
                  ),
                ),
              LayoutBuilder(
                builder: (context, box) {
                  final buttons = [
                    OutlinedButton(
                      onPressed: onClose,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: showInstruction
                            ? WayFloTokens.destructive
                            : NavColors.red,
                        minimumSize: showInstruction
                            ? const Size(0, WayFloTokens.controlHeight)
                            : null,
                        shape: showInstruction
                            ? const RoundedRectangleBorder(
                                borderRadius: WayFloTokens.radiusButton,
                              )
                            : null,
                      ),
                      child: const Text('Dừng'),
                    ),
                    if (controller.stepIndex > 0)
                      OutlinedButton(
                        onPressed: controller.previous,
                        child: const Text('Trước'),
                      ),
                    FilledButton(
                      key: const ValueKey('route-next-step'),
                      style: showInstruction
                          ? FilledButton.styleFrom(
                              backgroundColor: WayFloTokens.brandBlue,
                              minimumSize: const Size(
                                0,
                                WayFloTokens.controlHeight,
                              ),
                              shape: const RoundedRectangleBorder(
                                borderRadius: WayFloTokens.radiusButton,
                              ),
                            )
                          : null,
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        controller.next();
                      },
                      child: Text(
                        controller.onLastStep
                            ? 'Đã đến nơi'
                            : vertical
                            ? 'Đã lên tầng'
                            : 'Tiếp theo',
                      ),
                    ),
                  ];
                  if (box.maxWidth <
                          (showInstruction && buttons.length == 2
                              ? 250
                              : 330) ||
                      MediaQuery.textScalerOf(context).scale(14) > 20) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final button in buttons)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: button,
                          ),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      for (var i = 0; i < buttons.length; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Expanded(
                          flex: i == buttons.length - 1 ? 2 : 1,
                          child: buttons[i],
                        ),
                      ],
                    ],
                  );
                },
              ),
              if (!showInstruction && onRelocalize != null)
                TextButton.icon(
                  onPressed: onRelocalize,
                  icon: const Icon(Icons.qr_code_scanner_rounded, size: 20),
                  label: Text(
                    vertical ? 'Quét QR xác nhận' : 'Xác định lại vị trí',
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class RouteArrivalPanel extends StatefulWidget {
  const RouteArrivalPanel({
    super.key,
    required this.destination,
    required this.endsBeside,
    required this.onDone,
    required this.onReview,
    this.next,
    this.onDetails,
  });

  final String destination;
  final bool endsBeside;
  final VoidCallback onDone;
  final ValueChanged<int> onReview;
  final Widget? next;
  final VoidCallback? onDetails;

  @override
  State<RouteArrivalPanel> createState() => _RouteArrivalPanelState();
}

class _RouteArrivalPanelState extends State<RouteArrivalPanel> {
  int _rating = 0;

  @override
  Widget build(BuildContext context) => NavPanel(
    maxHeight: widget.next == null ? 360 : 500,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              children: [
                const Icon(
                  Icons.check_circle_outline_rounded,
                  color: WayFloTokens.successText,
                  size: 48,
                ),
                const SizedBox(height: 12),
                Text(
                  widget.endsBeside
                      ? 'Bạn đã đến gần ${widget.destination}'
                      : 'Bạn đã đến ${widget.destination}',
                  textAlign: TextAlign.center,
                  style: const MapText.pageTitle(color: NavColors.ink),
                ),
                if (widget.endsBeside)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Bản vẽ chưa có lối vào, địa điểm ở ngay bên cạnh.',
                      textAlign: TextAlign.center,
                      style: MapText.caption(color: NavColors.muted),
                    ),
                  ),
                ExpansionTile(
                  title: const Text('Đánh giá trải nghiệm'),
                  subtitle: const Text('Không bắt buộc'),
                  children: [
                    Wrap(
                      alignment: WrapAlignment.center,
                      children: [
                        for (var value = 1; value <= 5; value++)
                          IconButton(
                            tooltip: '$value sao',
                            onPressed: () => setState(() => _rating = value),
                            icon: Icon(
                              value <= _rating
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                              color: WayFloTokens.warning,
                            ),
                          ),
                      ],
                    ),
                    TextButton(
                      onPressed: _rating == 0
                          ? null
                          : () => widget.onReview(_rating),
                      child: const Text('Đánh giá ngay'),
                    ),
                  ],
                ),
                if (widget.next != null) widget.next!,
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: widget.onDone, child: const Text('Hoàn thành')),
        if (widget.onDetails != null)
          TextButton(
            onPressed: widget.onDetails,
            child: const Text('Xem cửa hàng'),
          ),
      ],
    ),
  );
}

/// "Thang máy đang bảo trì, dự kiến mở lại lúc 15:30. Đường đi vòng thêm 20 m."
class RouteNoticeBanner extends StatelessWidget {
  const RouteNoticeBanner({super.key, required this.notices});

  final List<RouteNotice> notices;

  @override
  Widget build(BuildContext context) {
    if (notices.isEmpty) return const SizedBox.shrink();
    final extra = notices.first.detourExtraM;
    return InkWell(
      borderRadius: MapGeometry.control,
      onTap: () => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        backgroundColor: WayFloTokens.bgTint,
        builder: (c) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.alt_route_rounded,
                  color: NavColors.amber,
                  size: 28,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Cập nhật lộ trình',
                  style: MapText.pageTitle(color: NavColors.ink),
                ),
                const SizedBox(height: 12),
                for (final notice in notices)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(notice.sentence),
                  ),
                if (extra >= 1) Text('Đường đi vòng thêm ${extra.round()} m.'),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.pop(c),
                  child: const Text('Xem tuyến đường'),
                ),
              ],
            ),
          ),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: NavColors.amber.withValues(alpha: 0.14),
          borderRadius: MapGeometry.control,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.alt_route_rounded,
              size: 18,
              color: NavColors.amber,
            ),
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
      ),
    );
  }
}
