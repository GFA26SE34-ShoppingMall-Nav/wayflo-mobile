import 'package:wayflo_mobile/core/widgets/wayflo_overlays.dart';
import 'package:wayflo_mobile/core/widgets/sheet_scroll_content.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import 'package:wayflo_mobile/core/widgets/app_sheet_handle.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_poi_list_page.dart'
    show catalogFloorLabel;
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
        AppBackButton(tooltip: 'Đóng lộ trình', onPressed: onClose),
        Expanded(
          child: Text(
            '${controller.start?.title ?? controller.result?.from ?? ''} → ${controller.destination.name}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: WayFloTypography.button.copyWith(color: NavColors.ink),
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
    required this.controller,
    required this.route,
    required this.onStart,
    required this.onChange,
    required this.onClose,
    this.initiallyExpanded = false,
    this.onOverview,
  });

  final RouteController controller;
  final RouteResult route;

  final VoidCallback onStart;
  final VoidCallback onChange;
  final VoidCallback onClose;
  final bool initiallyExpanded;
  final VoidCallback? onOverview;

  @override
  State<RouteOverviewPanel> createState() => _RouteOverviewPanelState();
}

class _RouteOverviewPanelState extends State<RouteOverviewPanel> {
  late bool _expanded = widget.initiallyExpanded;
  final _scrollController = ScrollController();
  double _dragDistance = 0;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _setExpanded(bool value) {
    if (_expanded == value) return;
    setState(() => _expanded = value);
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  Widget _dragRegion(Widget child) => GestureDetector(
    key: const ValueKey('route-sheet-drag-handle'),
    behavior: HitTestBehavior.opaque,
    onVerticalDragStart: (_) => _dragDistance = 0,
    onVerticalDragUpdate: (details) => _dragDistance += details.delta.dy,
    onVerticalDragEnd: (details) {
      final velocity = details.primaryVelocity ?? 0;
      if (_dragDistance < -24 || velocity < -150) _setExpanded(true);
      if (_dragDistance > 24 || velocity > 150) _setExpanded(false);
    },
    child: Semantics(
      label: 'Bảng lộ trình',
      expanded: _expanded,
      onIncrease: () => _setExpanded(true),
      onDecrease: () => _setExpanded(false),
      child: child,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final route = widget.route;
    return GestureDetector(
      key: const ValueKey('route-sheet-gesture'),
      onVerticalDragEnd: (details) {
        if ((details.primaryVelocity ?? 0) < 0) _setExpanded(true);
        if ((details.primaryVelocity ?? 0) > 0) _setExpanded(false);
      },
      child: NavPanel(
        showHandle: false,
        background: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [WayFloTokens.mapCanvas, WayFloTokens.bgPrimary],
          stops: [0, .55],
        ),
        maxHeight: MediaQuery.sizeOf(context).height * (_expanded ? .68 : .52),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _dragRegion(
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AppSheetHandle(height: WayFloTokens.space20),
                  Row(
                    children: [
                      Expanded(
                        child: Text('Lộ trình', style: WayFloTypography.title3),
                      ),
                      IconButton(
                        tooltip: 'Chỉnh sửa lộ trình',
                        onPressed: widget.onChange,
                        icon: const Icon(
                          Icons.edit_outlined,
                          color: WayFloTokens.brandBlue,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Flexible(
              child: NotificationListener<OverscrollNotification>(
                onNotification: (notification) {
                  if (notification.dragDetails != null) {
                    if (!_expanded &&
                        notification.overscroll > WayFloTokens.space12) {
                      _setExpanded(true);
                    }
                    if (_expanded &&
                        notification.overscroll < -WayFloTokens.space12) {
                      _setExpanded(false);
                    }
                  }
                  return false;
                },
                child: SingleChildScrollView(
                  controller: _scrollController,
                  physics: const ClampingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: WayFloTokens.space12,
                        runSpacing: WayFloTokens.space4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            route.durationLabel,
                            style: WayFloTypography.title2,
                          ),
                          Text(
                            route.distanceLabel,
                            style: WayFloTypography.footnote.copyWith(
                              color: WayFloTokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: WayFloTokens.space12),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final stacked =
                              constraints.maxWidth < 300 ||
                              MediaQuery.textScalerOf(context).scale(16) > 22;
                          final origin = _RouteEndpointIdentity(
                            name: route.from,
                            icon: Icons.my_location_outlined,
                          );
                          final destination = _RouteEndpointIdentity(
                            name: route.to,
                            icon: Icons.place_outlined,
                          );
                          if (stacked) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                origin,
                                const SizedBox(height: WayFloTokens.space8),
                                destination,
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(flex: 6, child: origin),
                              const Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: WayFloTokens.space8,
                                ),
                                child: Icon(
                                  Icons.arrow_forward_rounded,
                                  color: WayFloTokens.brandBlue,
                                  size: WayFloTokens.space20,
                                ),
                              ),
                              Expanded(flex: 5, child: destination),
                            ],
                          );
                        },
                      ),
                      if (route.notices.isNotEmpty) ...[
                        const SizedBox(height: WayFloTokens.space8),
                        RouteNoticeBanner(notices: route.notices),
                      ],
                      if (_expanded) ...[
                        const SizedBox(height: WayFloTokens.space12),
                        const Divider(
                          height: WayFloTokens.space16,
                          color: WayFloTokens.borderSubtle,
                        ),
                        Text(
                          'Chỉ đường tới ${route.to}',
                          style: WayFloTypography.headline,
                        ),
                        const SizedBox(height: WayFloTokens.space8),
                        _buildRouteModes(),
                        const SizedBox(height: WayFloTokens.space12),
                        _buildRouteSteps(),
                      ],
                      if (route.endsBeside)
                        const Padding(
                          padding: EdgeInsets.only(top: WayFloTokens.space8),
                          child: Text(
                            'Bản vẽ không có lối vào địa điểm này, đường dẫn tới ngay bên cạnh.',
                            style: WayFloTypography.caption,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: WayFloTokens.space16),
            WayFloButton(
              label: 'Bắt đầu',
              icon: Icons.near_me_outlined,
              onPressed: widget.controller.switchingTo == null
                  ? widget.onStart
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRouteModes() {
    final controller = widget.controller;
    final selectedMode = controller.switchingTo ?? controller.mode;
    final modes = RouteMode.values
        .where(
          (mode) => mode == controller.mode || controller.isModeAvailable(mode),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: IntrinsicWidth(
                child: Row(
                  spacing: WayFloTokens.space8,
                  children: [
                    for (final mode in modes)
                      Expanded(
                        child: _OverviewModeButton(
                          mode: mode,
                          selected: mode == selectedMode,
                          onPressed: controller.switchingTo == null
                              ? () => controller.switchMode(mode)
                              : null,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (controller.switchingTo != null) const LinearProgressIndicator(),
        if (controller.modeError case final error?)
          Text(
            error,
            style: WayFloTypography.caption.copyWith(
              color: WayFloTokens.destructive,
            ),
          ),
      ],
    );
  }

  Widget _buildRouteSteps() {
    final route = widget.route;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _RouteDetailRow(
          icon: Icons.location_on_outlined,
          label: 'Xuất phát từ ${route.from}',
        ),
        for (final step in route.steps)
          _RouteDetailRow(
            icon: stepIcon(step),
            label: step.text,
            distanceM: step.distanceM,
          ),
        if (!route.steps.any((step) => step.kind == RouteStepKind.arrive))
          _RouteDetailRow(icon: Icons.flag_outlined, label: 'Đến ${route.to}'),
      ],
    );
  }
}

class _OverviewModeButton extends StatelessWidget {
  const _OverviewModeButton({
    required this.mode,
    required this.selected,
    required this.onPressed,
  });

  final RouteMode mode;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final fill = selected ? WayFloTokens.brandBlue : WayFloTokens.bgPrimary;
    final foreground = selected
        ? WayFloTokens.bgPrimary
        : WayFloTokens.textPrimary;
    return Semantics(
      selected: selected,
      child: OutlinedButton(
        onPressed: onPressed,
        style:
            OutlinedButton.styleFrom(
              backgroundColor: fill,
              disabledBackgroundColor: fill,
              foregroundColor: foreground,
              disabledForegroundColor: selected
                  ? foreground
                  : WayFloTokens.textSecondary,
              side: BorderSide(
                color: selected
                    ? WayFloTokens.brandBlue
                    : WayFloTokens.borderSubtle,
              ),
              shape: const RoundedRectangleBorder(
                borderRadius: WayFloTokens.radiusButton,
              ),
              minimumSize: const Size(0, WayFloTokens.controlHeight),
              padding: const EdgeInsets.symmetric(
                horizontal: WayFloTokens.space8,
                vertical: WayFloTokens.space8,
              ),
              textStyle: WayFloTypography.button.copyWith(
                fontSize: WayFloTypography.footnoteSize,
              ),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ).copyWith(
              backgroundBuilder: (context, states, child) =>
                  child ?? const SizedBox.shrink(),
            ),
        child: Text(mode.label, softWrap: false),
      ),
    );
  }
}

class _RouteEndpointIdentity extends StatelessWidget {
  const _RouteEndpointIdentity({required this.name, required this.icon});

  final String name;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: WayFloTokens.space20, color: WayFloTokens.brandBlue),
        const SizedBox(width: WayFloTokens.space8),
        Expanded(
          child: Text(
            name,
            style: WayFloTypography.subheadline.copyWith(
              fontWeight: WayFloTypography.semibold,
            ),
          ),
        ),
      ],
    );
  }
}

class _RouteDetailRow extends StatelessWidget {
  const _RouteDetailRow({
    required this.icon,
    required this.label,
    this.distanceM,
  });

  final IconData icon;
  final String label;
  final double? distanceM;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsetsDirectional.only(start: WayFloTokens.space12),
    decoration: const BoxDecoration(
      border: BorderDirectional(
        start: BorderSide(color: WayFloTokens.borderSubtle),
      ),
    ),
    padding: const EdgeInsets.symmetric(
      horizontal: WayFloTokens.space12,
      vertical: WayFloTokens.space8,
    ),
    child: Row(
      children: [
        Container(
          width: WayFloTokens.space40,
          height: WayFloTokens.space40,
          decoration: const BoxDecoration(
            color: WayFloTokens.selectedFill,
            borderRadius: WayFloTokens.radiusControl,
          ),
          child: Icon(
            icon,
            size: WayFloTokens.space20,
            color: WayFloTokens.actionBlue,
          ),
        ),
        const SizedBox(width: WayFloTokens.space12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: WayFloTypography.headline),
              if (distanceM case final metres?
                  when metres.isFinite && metres > 0)
                Text(
                  '${metres.round()} m',
                  style: WayFloTypography.caption.copyWith(
                    color: WayFloTokens.brandBlue,
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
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
                AppBackButton(tooltip: 'Quay lại', onPressed: onBack),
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
                      style: WayFloTypography.caption.copyWith(
                        color: NavColors.muted,
                      ),
                    ),
                    if (step.kind == RouteStepKind.walk &&
                        step.distanceM != null)
                      Text(
                        '${step.distanceM!.round()} m',
                        style: WayFloTypography.title1.copyWith(
                          color: NavColors.ink,
                        ),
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
                      style: WayFloTypography.headline.copyWith(
                        color: NavColors.ink,
                      ),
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
class RouteGuidancePanel extends StatefulWidget {
  const RouteGuidancePanel({
    super.key,
    required this.controller,
    required this.floorTitle,
    required this.onClose,
    this.showInstruction = true,
    this.onRelocalize,
    this.journeyTitle,
    this.floorOrders = const {},
  });
  final Map<String, int> floorOrders;
  final RouteController controller;
  final String floorTitle;
  final VoidCallback onClose;
  final bool showInstruction;
  final VoidCallback? onRelocalize;
  final String? journeyTitle;

  @override
  State<RouteGuidancePanel> createState() => _RouteGuidancePanelState();
}

class _RouteGuidancePanelState extends State<RouteGuidancePanel> {
  bool _collapsed = false;
  double _drag = 0;
  RouteController get controller => widget.controller;
  String get floorTitle => widget.floorTitle;
  VoidCallback get onClose => widget.onClose;
  bool get showInstruction => widget.showInstruction;
  VoidCallback? get onRelocalize => widget.onRelocalize;
  String? get journeyTitle => widget.journeyTitle;

  Widget _dragHandle({Widget? child}) => GestureDetector(
    key: const ValueKey('guidance-sheet-handle'),
    behavior: HitTestBehavior.opaque,
    onTap: () => setState(() => _collapsed = !_collapsed),
    onVerticalDragStart: (_) => _drag = 0,
    onVerticalDragUpdate: (details) => _drag += details.delta.dy,
    onVerticalDragEnd: (details) {
      final velocity = details.primaryVelocity ?? 0;
      if (_drag.abs() > 24 || velocity.abs() > 250) {
        setState(
          () => _collapsed = velocity.abs() > 250 ? velocity > 0 : _drag > 0,
        );
      }
    },
    child: child ?? const Center(child: AppSheetHandle(height: 28)),
  );

  Future<void> _steps(BuildContext context) => showWayFloGlassSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: WayFloTokens.bgTint,
    builder: (context) => SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .68,
        child: SheetScrollContent(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          header: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Các chặng',
                    style: WayFloTypography.title1.copyWith(
                      color: NavColors.ink,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              controller.destination.name,
              style: WayFloTypography.body.copyWith(color: NavColors.ink),
            ),
            if (controller.result case final result?)
              Text(
                '${result.durationLabel} · ${result.distanceLabel}',
                style: WayFloTypography.caption.copyWith(
                  color: NavColors.muted,
                ),
              ),
            const SizedBox(height: 16),
          ],
          children: [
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
                    subtitle: Text('Mốc ${i + 1}'),
                    selected: i == controller.stepIndex,
                    onTap: () {
                      controller.goToStep(i);
                      Navigator.pop(context);
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );

  String _verticalAction() {
    final route = controller.result;
    if (route == null) return 'Đã chuyển tầng';
    final index =
        route.steps
            .take(controller.stepIndex + 1)
            .where((step) => step.kind == RouteStepKind.vertical)
            .length -
        1;
    final transfer = route.transitions.elementAtOrNull(index);
    final from = widget.floorOrders[transfer?.fromFloorId];
    final to = widget.floorOrders[transfer?.toFloorId];
    if (from == null || to == null || from == to) return 'Đã chuyển tầng';
    return to > from ? 'Đã lên tầng' : 'Đã xuống tầng';
  }

  Widget _approvedGuidance(BuildContext context, RouteStep step) {
    final vertical = step.kind == RouteStepKind.vertical;
    final distance = step.distanceM;
    final distanceLabel = distance != null && distance.isFinite && distance > 0
        ? '${distance.round()} m'
        : null;
    final count = controller.stepCount;
    final current = controller.stepIndex + 1;
    final nextLabel = controller.onLastStep
        ? 'Đã đến nơi'
        : vertical
        ? _verticalAction()
        : 'Tiếp theo';
    final hint = vertical
        ? switch (nextLabel) {
            'Đã lên tầng' => 'Xác nhận khi bạn đã lên tầng',
            'Đã xuống tầng' => 'Xác nhận khi bạn đã xuống tầng',
            _ => 'Xác nhận khi bạn đã chuyển tầng',
          }
        : null;
    final buttonShape = const RoundedRectangleBorder(
      borderRadius: WayFloTokens.radiusControl,
    );
    final buttonStyle =
        FilledButton.styleFrom(
          minimumSize: const Size(
            WayFloTokens.minimumTouchTarget,
            WayFloTokens.mapControlSize,
          ),
          backgroundColor: WayFloTokens.brandBlue,
          foregroundColor: WayFloTokens.textInverse,
          textStyle: WayFloTypography.button,
          padding: const EdgeInsets.symmetric(
            horizontal: WayFloTokens.space8,
            vertical: WayFloTokens.space12,
          ),
          elevation: 0,
          shadowColor: WayFloTokens.transparent,
          side: BorderSide.none,
          shape: buttonShape,
        ).copyWith(
          backgroundBuilder: (context, states, child) =>
              child ?? const SizedBox.shrink(),
        );
    return NavPanel(
      showHandle: false,
      maxHeight: MediaQuery.sizeOf(context).height * .48,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _dragHandle(
              child: Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                        onPressed: () => _steps(context),
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          alignment: AlignmentDirectional.centerStart,
                        ),
                        child: Text(
                          'MỐC $current/$count',
                          style: WayFloTypography.headline.copyWith(
                            color: WayFloTokens.brandBlue,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (distanceLabel != null)
                    Text(
                      distanceLabel,
                      style: WayFloTypography.subheadline.copyWith(
                        color: WayFloTokens.textSecondary,
                      ),
                    ),
                  const SizedBox(width: WayFloTokens.space8),
                  Tooltip(
                    message: 'Dừng chỉ đường',
                    child: TextButton(
                      onPressed: onClose,
                      style: TextButton.styleFrom(
                        foregroundColor: WayFloTokens.textPrimary,
                      ),
                      child: const Text('Dừng'),
                    ),
                  ),
                ],
              ),
            ),
            if (!_collapsed) ...[
              Semantics(
                key: const ValueKey('route-guidance-progress'),
                label: 'Tiến độ chỉ đường',
                value: '$current/$count',
                child: ExcludeSemantics(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      if (count * WayFloTokens.space8 > constraints.maxWidth) {
                        return LinearProgressIndicator(
                          value: current / count,
                          minHeight: WayFloTokens.space4,
                          color: WayFloTokens.brandBlue,
                          backgroundColor: WayFloTokens.borderSubtle,
                        );
                      }
                      return Row(
                        children: [
                          for (var i = 0; i < count; i++) ...[
                            if (i > 0)
                              const SizedBox(width: WayFloTokens.space4),
                            Expanded(
                              child: AnimatedContainer(
                                duration:
                                    MediaQuery.disableAnimationsOf(context)
                                    ? Duration.zero
                                    : WayFloTokens.motionFast,
                                height: WayFloTokens.space4,
                                decoration: BoxDecoration(
                                  color: i < current
                                      ? WayFloTokens.brandBlue
                                      : WayFloTokens.borderSubtle,
                                  borderRadius: WayFloTokens.radiusControl,
                                ),
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: WayFloTokens.space16),
            ],
            if (journeyTitle != null && !_collapsed)
              Padding(
                padding: const EdgeInsets.only(bottom: WayFloTokens.space8),
                child: Text(
                  journeyTitle!,
                  style: WayFloTypography.caption.copyWith(
                    color: WayFloTokens.textSecondary,
                  ),
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!_collapsed) ...[
                  Container(
                    width: WayFloTokens.space40,
                    height: WayFloTokens.space40,
                    decoration: const BoxDecoration(
                      color: WayFloTokens.selectedFill,
                      borderRadius: WayFloTokens.radiusControl,
                    ),
                    child: Icon(
                      stepIcon(step),
                      color: WayFloTokens.brandBlue,
                      size: WayFloTokens.space24,
                    ),
                  ),
                  const SizedBox(width: WayFloTokens.space12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        step.text.trim().isEmpty
                            ? 'Chưa có hướng dẫn cho chặng này'
                            : step.text,
                        style: WayFloTypography.headline.copyWith(
                          color: WayFloTokens.textPrimary,
                        ),
                      ),
                      if (hint != null && !_collapsed) ...[
                        const SizedBox(height: WayFloTokens.space4),
                        Text(
                          hint,
                          style: WayFloTypography.subheadline.copyWith(
                            color: WayFloTokens.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: WayFloTokens.space16),
            LayoutBuilder(
              builder: (context, box) {
                final previous = OutlinedButton(
                  onPressed: controller.stepIndex > 0
                      ? controller.previous
                      : null,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(
                      WayFloTokens.minimumTouchTarget,
                      WayFloTokens.mapControlSize,
                    ),
                    foregroundColor: WayFloTokens.textPrimary,
                    side: const BorderSide(color: WayFloTokens.controlBorder),
                    shape: buttonShape,
                    textStyle: WayFloTypography.button,
                    padding: const EdgeInsets.symmetric(
                      horizontal: WayFloTokens.space8,
                      vertical: WayFloTokens.space12,
                    ),
                  ),
                  child: const Text('Quay lại', textAlign: TextAlign.center),
                );
                final next = FilledButton(
                  key: const ValueKey('route-next-step'),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    controller.next();
                  },
                  style: buttonStyle,
                  child: Text(nextLabel, textAlign: TextAlign.center),
                );
                if (box.maxWidth < 250 ||
                    MediaQuery.textScalerOf(context).scale(14) > 20) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      previous,
                      const SizedBox(height: WayFloTokens.space8),
                      next,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: previous),
                    const SizedBox(width: WayFloTokens.space8),
                    Expanded(child: next),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final step = controller.currentStep;
    if (step == null) return const SizedBox.shrink();
    if (showInstruction) return _approvedGuidance(context, step);
    final vertical = step.kind == RouteStepKind.vertical;
    final distance = step.distanceM;
    final hasDistance =
        step.kind == RouteStepKind.walk &&
        distance != null &&
        distance.isFinite &&
        distance > 0;
    final distanceLabel = hasDistance ? '${distance.round()} m' : null;
    final instruction = step.text.trim();
    // The server may repeat the same distance at the end of its instruction.
    final shortInstruction = distanceLabel == null
        ? instruction
        : instruction.replaceFirst(
            RegExp(
              '(?:, (?:đi|walk) | for | )${RegExp.escape(distanceLabel)}'
              r'$',
              caseSensitive: false,
            ),
            '',
          );
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .42,
      ),
      decoration: BoxDecoration(
        color: showInstruction
            ? WayFloTokens.bgPrimary
            : WayFloTokens.glassSurface,
        borderRadius: showInstruction
            ? WayFloTokens.radiusSheet
            : MapGeometry.sheet,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: showInstruction
              ? const EdgeInsets.fromLTRB(
                  WayFloTokens.pageInset,
                  WayFloTokens.space8,
                  WayFloTokens.pageInset,
                  WayFloTokens.space16,
                )
              : const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showInstruction) ...[_dragHandle()],
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${journeyTitle == null ? '' : '$journeyTitle · '}Mốc ${controller.stepIndex + 1}/${controller.stepCount}${floorTitle.isEmpty ? '' : ' · ${showInstruction ? catalogFloorLabel(floorTitle) : floorTitle}'}',
                      style: showInstruction
                          ? WayFloTypography.caption.copyWith(
                              color: WayFloTokens.textSecondary,
                            )
                          : WayFloTypography.caption.copyWith(
                              color: NavColors.muted,
                            ),
                    ),
                  ),
                  Flexible(
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        onPressed: () => _steps(context),
                        style: showInstruction
                            ? TextButton.styleFrom(
                                foregroundColor: WayFloTokens.actionBlue,
                                textStyle: WayFloTypography.button,
                                shape: const RoundedRectangleBorder(
                                  borderRadius: WayFloTokens.radiusControl,
                                ),
                              )
                            : null,
                        child: const Text(
                          'Xem chặng',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Dừng chỉ đường',
                    onPressed: onClose,
                    color: showInstruction ? WayFloTokens.textSecondary : null,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              if (!_collapsed && showInstruction && controller.stepCount > 1)
                LayoutBuilder(
                  builder: (context, box) {
                    final count = controller.stepCount;
                    final current = controller.stepIndex + 1;
                    final canTapIndividualSteps =
                        box.maxWidth >= count * WayFloTokens.minimumTouchTarget;
                    return SizedBox(
                      height: WayFloTokens.minimumTouchTarget,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          TweenAnimationBuilder<double>(
                            tween: Tween(end: current / count),
                            duration: MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : WayFloTokens.motionStandard,
                            curve: WayFloTokens.motionCurve,
                            builder: (_, progress, _) =>
                                LinearProgressIndicator(
                                  value: progress,
                                  minHeight: WayFloTokens.space4,
                                  trackGap: 0,
                                  stopIndicatorRadius: 0,
                                  borderRadius: WayFloTokens.radiusControl,
                                  color: WayFloTokens.actionBlue,
                                  backgroundColor: WayFloTokens.borderSubtle,
                                  semanticsLabel: 'Tiến độ chỉ đường',
                                  semanticsValue: '$current/$count',
                                ),
                          ),
                          if (canTapIndividualSteps)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (var i = 0; i < count; i++)
                                  Expanded(
                                    child: Semantics(
                                      selected: i == controller.stepIndex,
                                      label: 'Mốc ${i + 1}',
                                      button: true,
                                      child: InkWell(
                                        onTap: () => controller.goToStep(i),
                                      ),
                                    ),
                                  ),
                              ],
                            )
                          else
                            Positioned.fill(
                              child: Semantics(
                                label: 'Chọn mốc chỉ đường',
                                button: true,
                                child: InkWell(onTap: () => _steps(context)),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              if (_collapsed)
                Text(shortInstruction, style: WayFloTypography.body)
              else if (showInstruction)
                AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : WayFloTokens.motionStandard,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position:
                          Tween(begin: const Offset(0, .14), end: Offset.zero)
                              .chain(
                                CurveTween(curve: WayFloTokens.motionCurve),
                              )
                              .animate(animation),
                      child: child,
                    ),
                  ),
                  child: Padding(
                    key: ValueKey(controller.stepIndex),
                    padding: const EdgeInsets.only(
                      bottom: WayFloTokens.space12,
                    ),
                    child: Row(
                      children: [
                        NavBadge(stepIcon(step), color: WayFloTokens.brandBlue),
                        const SizedBox(width: WayFloTokens.space12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (distanceLabel != null)
                                Text(
                                  distanceLabel,
                                  style: WayFloTypography.title1.copyWith(
                                    color: WayFloTokens.textPrimary,
                                  ),
                                ),
                              Text(
                                shortInstruction.isNotEmpty
                                    ? shortInstruction
                                    : 'Chưa có hướng dẫn cho chặng này',
                                style: WayFloTypography.body.copyWith(
                                  color: WayFloTokens.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else if (vertical)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    'Đã hoàn thành chuyển tầng?',
                    style: WayFloTypography.headline.copyWith(
                      color: NavColors.ink,
                    ),
                  ),
                ),
              LayoutBuilder(
                builder: (context, box) {
                  final buttons = [
                    if (showInstruction || controller.stepIndex > 0)
                      OutlinedButton(
                        onPressed: controller.stepIndex > 0
                            ? controller.previous
                            : null,
                        style: OutlinedButton.styleFrom(
                          backgroundColor: showInstruction
                              ? WayFloTokens.bgTint
                              : WayFloTokens.bgPrimary,
                          disabledBackgroundColor: showInstruction
                              ? WayFloTokens.disabled
                              : null,
                          disabledForegroundColor: showInstruction
                              ? WayFloTokens.disabledLabel
                              : null,
                          foregroundColor: WayFloTokens.actionBlue,
                          padding: showInstruction
                              ? const EdgeInsets.symmetric(
                                  horizontal: WayFloTokens.space8,
                                )
                              : null,
                          minimumSize: const Size(
                            WayFloTokens.minimumTouchTarget,
                            WayFloTokens.controlHeight,
                          ),
                          side: showInstruction
                              ? BorderSide.none
                              : const BorderSide(
                                  color: WayFloTokens.borderSubtle,
                                ),
                          shape: const RoundedRectangleBorder(
                            borderRadius: WayFloTokens.radiusButton,
                          ),
                          textStyle: WayFloTypography.button,
                        ),
                        child: showInstruction
                            ? const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.chevron_left_rounded,
                                    size: WayFloTokens.space20,
                                  ),
                                  Flexible(child: Text('Trước')),
                                ],
                              )
                            : const Text('Trước'),
                      ),
                    WayFloButton(
                      key: const ValueKey('route-next-step'),
                      expand: false,
                      compact: !showInstruction,
                      shape: const RoundedRectangleBorder(
                        borderRadius: WayFloTokens.radiusControl,
                      ),
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        controller.next();
                      },
                      label: controller.onLastStep
                          ? 'Đã đến nơi'
                          : vertical
                          ? _verticalAction()
                          : 'Tiếp theo',
                    ),
                  ];
                  if (box.maxWidth < 250 ||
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
                TweenAnimationBuilder<double>(
                  key: ValueKey(widget.destination),
                  tween: Tween(begin: .55, end: 1),
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : WayFloTokens.motionStandard,
                  curve: Curves.easeOutBack,
                  builder: (_, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                  child: const Icon(
                    Icons.check_circle_outline_rounded,
                    color: WayFloTokens.successText,
                    size: 48,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  widget.endsBeside
                      ? 'Bạn đã đến gần ${widget.destination}'
                      : 'Bạn đã đến ${widget.destination}',
                  textAlign: TextAlign.center,
                  style: WayFloTypography.title1.copyWith(color: NavColors.ink),
                ),
                if (widget.endsBeside)
                  Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Bản vẽ chưa có lối vào, địa điểm ở ngay bên cạnh.',
                      textAlign: TextAlign.center,
                      style: WayFloTypography.caption.copyWith(
                        color: NavColors.muted,
                      ),
                    ),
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

/// Shows the closure, its reopening date and time, and any extra distance.
class RouteNoticeBanner extends StatelessWidget {
  const RouteNoticeBanner({super.key, required this.notices});

  final List<RouteNotice> notices;

  @override
  Widget build(BuildContext context) {
    if (notices.isEmpty) return const SizedBox.shrink();
    final extra = notices.first.detourExtraM;
    return InkWell(
      borderRadius: WayFloTokens.radiusControl,
      onTap: () => showWayFloGlassSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        backgroundColor: WayFloTokens.bgTint,
        builder: (c) => SafeArea(
          child: SheetScrollContent(
            padding: const EdgeInsets.all(20),
            header: [
              const Icon(
                Icons.alt_route_rounded,
                color: NavColors.amber,
                size: 28,
              ),
              const SizedBox(height: 12),
              Text(
                'Cập nhật lộ trình',
                style: WayFloTypography.title1.copyWith(color: NavColors.ink),
              ),
              const SizedBox(height: 12),
            ],
            children: [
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
      child: Container(
        padding: const EdgeInsets.all(WayFloTokens.space12),
        decoration: BoxDecoration(
          color: WayFloTokens.warningFill,
          border: Border.all(color: WayFloTokens.warningBorder),
          borderRadius: WayFloTokens.radiusControl,
        ),
        child: Row(
          children: [
            const SizedBox.square(
              dimension: WayFloTokens.space40,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: WayFloTokens.warningBorder,
                  borderRadius: WayFloTokens.radiusControl,
                ),
                child: Icon(
                  Icons.alt_route_rounded,
                  size: WayFloTokens.space24,
                  color: WayFloTokens.warningText,
                ),
              ),
            ),
            const SizedBox(width: WayFloTokens.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (index, notice) in notices.indexed) ...[
                    if (index > 0) const SizedBox(height: WayFloTokens.space4),
                    Text(
                      notice.statusText,
                      style: WayFloTypography.footnote.copyWith(
                        fontWeight: WayFloTypography.bold,
                        color: NavColors.ink,
                      ),
                    ),
                    if (notice.reopeningSchedule(dateSeparator: ' · ')
                        case final schedule?)
                      Text(
                        'Mở lại dự kiến $schedule',
                        style: WayFloTypography.caption.copyWith(
                          color: WayFloTokens.textSecondary,
                        ),
                      ),
                  ],
                  if (extra >= 1)
                    Text.rich(
                      TextSpan(
                        text: 'Đi vòng thêm ',
                        children: [
                          TextSpan(
                            text: '${extra.round()} m',
                            style: const TextStyle(
                              fontWeight: WayFloTypography.bold,
                            ),
                          ),
                        ],
                      ),
                      style: WayFloTypography.footnote.copyWith(
                        color: WayFloTokens.warningText,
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
