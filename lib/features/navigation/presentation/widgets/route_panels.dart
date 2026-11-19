import 'package:wayflo_mobile/core/widgets/sheet_scroll_content.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';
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
    required this.floorTitles,
    required this.shownFloorId,
    required this.onFloor,
    required this.onStart,
    required this.onChange,
    required this.onClose,
    this.initiallyExpanded = false,
    this.onOverview,
  });

  final RouteController controller;
  final RouteResult route;

  final Map<String, String> floorTitles;
  final String? shownFloorId;
  final ValueChanged<String> onFloor;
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
  bool _showModes = false;
  bool _collapsed = false;
  double _drag = 0;

  void _setExpanded(bool expanded) => setState(() {
    _expanded = expanded;
    _collapsed = false;
    _showModes = false;
  });

  String _floorTitle(String id) =>
      catalogFloorLabel(widget.floorTitles[id] ?? 'Tầng');

  @override
  Widget build(BuildContext context) {
    final route = widget.route;
    return Semantics(
      label: 'Bảng lộ trình',
      onIncrease: () => _setExpanded(true),
      onDecrease: () => _setExpanded(false),
      child: GestureDetector(
        key: const ValueKey('route-sheet-gesture'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _setExpanded(!_expanded),
        onVerticalDragStart: (_) => _drag = 0,
        onVerticalDragUpdate: (details) => _drag += details.delta.dy,
        onVerticalDragEnd: (details) {
          final velocity = details.primaryVelocity ?? 0;
          if (_drag.abs() > 28 || velocity.abs() > 250) {
            final expand = velocity.abs() > 250 ? velocity < 0 : _drag < 0;
            if (!expand && !_expanded) {
              setState(() {
                _collapsed = true;
                _showModes = false;
              });
            } else {
              _setExpanded(expand);
            }
          }
        },
        child: _collapsed
            ? NavPanel(
                maxHeight: 180,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${route.from} → ${route.to}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: WayFloTypography.headline,
                      ),
                    ),
                    const SizedBox(width: 12),
                    TextButton(
                      onPressed: () {
                        widget.onOverview?.call();
                        _setExpanded(false);
                      },
                      child: const Text('Xem lộ trình'),
                    ),
                  ],
                ),
              )
            : NavPanel(
                maxHeight:
                    MediaQuery.sizeOf(context).height * (_expanded ? .68 : .46),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Flexible(
                      child: SingleChildScrollView(
                        key: ValueKey(_expanded),
                        primary: false,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    key: _expanded
                                        ? null
                                        : const ValueKey('route-sheet-expand'),
                                    borderRadius: WayFloTokens.radiusControl,
                                    onTap: () => _setExpanded(!_expanded),
                                    child: Text(
                                      _expanded
                                          ? 'Chi tiết lộ trình'
                                          : '${route.from} → ${route.to}',
                                      style: WayFloTypography.title2,
                                    ),
                                  ),
                                ),
                                if (_expanded)
                                  IconButton(
                                    tooltip: 'Đóng lộ trình',
                                    onPressed: widget.onClose,
                                    icon: const Icon(Icons.close_rounded),
                                  ),
                              ],
                            ),
                            Text(
                              '${route.durationLabel} · ${route.distanceLabel} · '
                              '${route.transitions.length} lần chuyển tầng',
                              style: WayFloTypography.body.copyWith(
                                color: WfDashColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: WayFloTokens.space12),
                            _RouteModeSelector(
                              controller: widget.controller,
                              detailed: _expanded,
                              open: _showModes,
                              onToggle: () => setState(() {
                                _expanded = true;
                                _showModes = !_showModes;
                              }),
                              onSelected: (mode) {
                                setState(() => _showModes = false);
                                widget.controller.switchMode(mode);
                              },
                            ),
                            if (route.notices.isNotEmpty) ...[
                              const SizedBox(height: WayFloTokens.space8),
                              RouteNoticeBanner(notices: route.notices),
                            ],
                            if (_expanded) ...[
                              const SizedBox(height: WayFloTokens.space12),
                              if (route.endsBeside)
                                const Text(
                                  'Bản vẽ không có lối vào địa điểm này, đường dẫn tới ngay bên cạnh.',
                                  style: WayFloTypography.caption,
                                ),
                              _buildFloorDetails(),
                            ] else if (route.floorIds.isNotEmpty) ...[
                              const SizedBox(height: WayFloTokens.space8),
                              _RouteFloorTimeline(
                                floors: route.floorIds,
                                floorTitle: _floorTitle,
                                shownFloorId: widget.shownFloorId,
                                onFloor: widget.onFloor,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: WayFloTokens.space8),
                    if (_expanded)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: widget.onChange,
                          child: const Text('Thay đổi'),
                        ),
                      ),
                    AppPrimaryButton(
                      text: 'Bắt đầu',
                      onPressed: widget.controller.switchingTo == null
                          ? widget.onStart
                          : null,
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildFloorDetails() {
    final route = widget.route;
    final floors = route.floorIds;
    var currentFloor = floors.firstOrNull;
    String? previousHeading;
    final instructions = <Widget>[];
    if (currentFloor != null) {
      instructions.add(_floorHeading(currentFloor, 0));
      previousHeading = currentFloor;
    }
    instructions.add(
      _RouteDetailRow(
        icon: Icons.location_on_outlined,
        label: 'Xuất phát từ ${route.from}',
      ),
    );
    var transferIndex = 0;
    for (var index = 0; index < route.steps.length; index++) {
      final step = route.steps[index];
      final transfer = step.kind == RouteStepKind.vertical
          ? route.transitions.elementAtOrNull(transferIndex++)
          : null;
      final legIndex = route.legIndexOfStep(index);
      currentFloor =
          step.floorId ??
          transfer?.fromFloorId ??
          (legIndex == null ? null : route.legs[legIndex].floorId) ??
          (step.kind == RouteStepKind.arrive
              ? floors.lastOrNull
              : currentFloor);
      if (currentFloor != null && currentFloor != previousHeading) {
        instructions.add(
          _floorHeading(currentFloor, floors.indexOf(currentFloor)),
        );
        previousHeading = currentFloor;
      }
      instructions.add(_RouteDetailRow(icon: stepIcon(step), label: step.text));
      currentFloor = transfer?.toFloorId ?? currentFloor;
    }
    if (!route.steps.any((step) => step.kind == RouteStepKind.arrive)) {
      final lastFloor = floors.lastOrNull;
      if (lastFloor != null && lastFloor != previousHeading) {
        instructions.add(_floorHeading(lastFloor, floors.length - 1));
      }
      instructions.add(
        _RouteDetailRow(icon: Icons.flag_outlined, label: 'Đến ${route.to}'),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: instructions,
    );
  }

  Widget _floorHeading(String id, int index) => Padding(
    padding: const EdgeInsets.only(top: WayFloTokens.space8),
    child: Semantics(
      header: true,
      child: Material(
        color: index == 0
            ? WfDashColors.selectedBackground
            : index.isOdd
            ? WayFloTokens.successFill
            : WayFloTokens.bgTint,
        borderRadius: WayFloTokens.radiusControl,
        child: InkWell(
          borderRadius: WayFloTokens.radiusControl,
          onTap: () => widget.onFloor(id),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: WayFloTokens.space12,
              vertical: WayFloTokens.space8,
            ),
            child: Text(_floorTitle(id), style: WayFloTypography.headline),
          ),
        ),
      ),
    ),
  );
}

class _RouteModeSelector extends StatelessWidget {
  const _RouteModeSelector({
    required this.controller,
    required this.detailed,
    required this.open,
    required this.onToggle,
    required this.onSelected,
  });

  final RouteController controller;
  final bool detailed;
  final bool open;
  final VoidCallback onToggle;
  final ValueChanged<RouteMode> onSelected;

  @override
  Widget build(BuildContext context) {
    final busy = controller.switchingTo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton(
          key: const ValueKey('route-mode-selector'),
          onPressed: onToggle,
          style: OutlinedButton.styleFrom(
            backgroundColor: detailed
                ? WfDashColors.selectedBackground
                : WayFloTokens.bgPrimary,
            foregroundColor: WayFloTokens.actionBlue,
            side: detailed
                ? BorderSide.none
                : const BorderSide(color: WayFloTokens.actionBlue),
            minimumSize: const Size(0, WayFloTokens.minimumTouchTarget),
            padding: const EdgeInsets.symmetric(
              horizontal: WayFloTokens.space12,
              vertical: WayFloTokens.space8,
            ),
            shape: const RoundedRectangleBorder(
              borderRadius: WayFloTokens.radiusControl,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  detailed && open
                      ? 'Tùy chọn lộ trình'
                      : (busy ?? controller.mode).label,
                  style: WayFloTypography.button,
                ),
              ),
              if (busy != null)
                const SizedBox.square(
                  dimension: WayFloTokens.space16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              Icon(open ? Icons.expand_less : Icons.expand_more),
            ],
          ),
        ),
        if (open)
          for (final mode in RouteMode.values)
            Semantics(
              selected: controller.mode == mode,
              child: TextButton(
                key: ValueKey('route-mode-${mode.code}'),
                onPressed: controller.isModeAvailable(mode)
                    ? () => onSelected(mode)
                    : null,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, WayFloTokens.minimumTouchTarget),
                  backgroundColor: controller.mode == mode
                      ? WfDashColors.selectedBackground
                      : null,
                  shape: const RoundedRectangleBorder(
                    borderRadius: WayFloTokens.radiusControl,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        controller.isModeAvailable(mode)
                            ? mode.label
                            : '${mode.label} · Không có đường',
                        style: WayFloTypography.body.copyWith(
                          color: controller.isModeAvailable(mode)
                              ? WfDashColors.text
                              : WfDashColors.textSecondary,
                        ),
                      ),
                    ),
                    if (controller.mode == mode)
                      const Icon(Icons.check, color: WayFloTokens.actionBlue),
                  ],
                ),
              ),
            ),
        if (controller.modeError case final error?)
          Text(
            error,
            style: WayFloTypography.caption.copyWith(
              color: WfDashColors.danger,
            ),
          ),
      ],
    );
  }
}

class _RouteFloorTimeline extends StatelessWidget {
  const _RouteFloorTimeline({
    required this.floors,
    required this.floorTitle,
    required this.shownFloorId,
    required this.onFloor,
  });

  final List<String> floors;
  final String Function(String) floorTitle;
  final String? shownFloorId;
  final ValueChanged<String> onFloor;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = (floors.length * 80.0)
          .clamp(constraints.maxWidth, double.infinity)
          .toDouble();
      final lineInset = width / floors.length / 2;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: width,
          child: Stack(
            children: [
              if (floors.length > 1)
                Positioned(
                  left: lineInset,
                  right: lineInset,
                  top: WayFloTokens.space12,
                  child: const ColoredBox(
                    color: WayFloTokens.actionBlue,
                    child: SizedBox(height: 2),
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final id in floors)
                    Expanded(
                      child: Semantics(
                        selected: id == shownFloorId,
                        button: true,
                        child: InkWell(
                          onTap: () => onFloor(id),
                          borderRadius: WayFloTokens.radiusControl,
                          child: Padding(
                            padding: const EdgeInsets.all(WayFloTokens.space4),
                            child: Column(
                              children: [
                                Icon(
                                  id == shownFloorId
                                      ? Icons.radio_button_checked
                                      : Icons.circle,
                                  size: WayFloTokens.space16,
                                  color: WayFloTokens.actionBlue,
                                ),
                                const SizedBox(height: WayFloTokens.space4),
                                Text(
                                  floorTitle(id),
                                  textAlign: TextAlign.center,
                                  style: WayFloTypography.caption,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _RouteDetailRow extends StatelessWidget {
  const _RouteDetailRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: WayFloTokens.space12,
      vertical: WayFloTokens.space8,
    ),
    child: Row(
      children: [
        Icon(icon, size: WayFloTokens.space20, color: WayFloTokens.actionBlue),
        const SizedBox(width: WayFloTokens.space12),
        Expanded(child: Text(label, style: WayFloTypography.body)),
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
  });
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

  Widget _dragHandle() => GestureDetector(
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
    child: const Center(child: AppSheetHandle(height: 28)),
  );

  Future<void> _steps(BuildContext context) => showModalBottomSheet<void>(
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
                IconButton(
                  tooltip: 'Đóng',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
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
                          ? 'Đã lên tầng'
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
                style: WayFloTypography.caption.copyWith(color: NavColors.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
