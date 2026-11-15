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
    required this.floorTitles,
    required this.shownFloorId,
    required this.onFloor,
    required this.onStart,
    required this.onChange,
    required this.onClose,
    this.initiallyExpanded = false,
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
      onTap: () => setState(() => _expanded = !_expanded),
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
              controller: widget.controller,
              route: widget.route,
              floorTitles: widget.floorTitles,
              shownFloorId: widget.shownFloorId,
              onFloor: widget.onFloor,
              onStart: widget.onStart,
              onChange: widget.onChange,
              onClose: widget.onClose,
            )
          : NavPanel(
              maxHeight: 300,
              child: SingleChildScrollView(
                child: Column(
                  key: const ValueKey('route-sheet-expand'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Tooltip(
                      message: 'Thay đổi lộ trình',
                      child: InkWell(
                        onTap: widget.onChange,
                        borderRadius: WayFloTokens.radiusControl,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: WayFloTokens.space8,
                            vertical: WayFloTokens.space8,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: _OverviewEndpoint(
                                  label: 'Điểm đi',
                                  name: widget.route.from,
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: WayFloTokens.space16,
                                ),
                                child: Icon(
                                  Icons.arrow_forward_rounded,
                                  color: WayFloTokens.brandBlue,
                                ),
                              ),
                              Expanded(
                                child: _OverviewEndpoint(
                                  label: 'Điểm đến',
                                  name: widget.route.to,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const Divider(
                      height: WayFloTokens.space24,
                      color: WayFloTokens.borderSubtle,
                    ),
                    RouteModeBar(controller: widget.controller),
                    const SizedBox(height: WayFloTokens.space16),
                    Wrap(
                      spacing: WayFloTokens.space24,
                      runSpacing: WayFloTokens.space12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.schedule_rounded,
                              color: WayFloTokens.brandBlue,
                            ),
                            const SizedBox(width: WayFloTokens.space8),
                            Text(
                              widget.route.durationLabel,
                              style: WayFloTypography.body,
                            ),
                          ],
                        ),
                        Text(
                          widget.route.distanceLabel,
                          style: WayFloTypography.body,
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.elevator_outlined,
                              color: WayFloTokens.brandBlue,
                            ),
                            const SizedBox(width: WayFloTokens.space8),
                            Flexible(
                              child: Text(
                                '${widget.route.transitions.length} lần chuyển tầng',
                                style: WayFloTypography.caption,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (widget.route.notices.isNotEmpty)
                      RouteNoticeBanner(notices: widget.route.notices),
                    const SizedBox(height: WayFloTokens.space24),
                    FilledButton.icon(
                      onPressed: widget.onStart,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        backgroundColor: WayFloTokens.brandBlue,
                        foregroundColor: WayFloTokens.textInverse,
                        textStyle: WayFloTypography.button,
                        shape: const RoundedRectangleBorder(
                          borderRadius: WayFloTokens.radiusControl,
                        ),
                      ),
                      icon: const Icon(Icons.near_me_outlined),
                      label: const Text('Bắt đầu'),
                    ),
                  ],
                ),
              ),
            ),
    ),
  );
}

class _OverviewEndpoint extends StatelessWidget {
  const _OverviewEndpoint({required this.label, required this.name});
  final String label, name;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: WayFloTypography.caption),
      const SizedBox(height: WayFloTokens.space4),
      Text(name, style: WayFloTypography.headline),
    ],
  );
}

class _RouteOverviewDetails extends StatelessWidget {
  const _RouteOverviewDetails({
    required this.controller,
    required this.route,
    required this.floorTitles,
    required this.shownFloorId,
    required this.onFloor,
    required this.onStart,
    required this.onChange,
    required this.onClose,
  });

  final RouteController controller;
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
          child: SheetScrollContent(
            header: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${route.distanceLabel} · ${route.durationLabel}',
                      style: WayFloTypography.title1.copyWith(
                        color: NavColors.ink,
                      ),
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
                style: WayFloTypography.caption.copyWith(
                  color: NavColors.muted,
                ),
              ),
              if (route.transitions.isNotEmpty)
                Text(
                  '· ${route.transitions.length} lần đổi tầng',
                  style: WayFloTypography.caption.copyWith(
                    color: NavColors.muted,
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: RouteModeBar(controller: controller),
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
            ],
            children: [
              if (route.notices.isNotEmpty)
                RouteNoticeBanner(notices: route.notices),
              if (route.endsBeside)
                Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Bản vẽ không có lối vào địa điểm này, đường dẫn tới ngay bên cạnh.',
                    style: WayFloTypography.caption.copyWith(
                      color: NavColors.muted,
                    ),
                  ),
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
        const SizedBox(height: 8),
        Row(
          children: [
            TextButton(onPressed: onChange, child: const Text('Thay đổi')),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.icon(
                onPressed: onStart,
                icon: const Icon(Icons.navigation_rounded, size: 20),
                label: const Text('Bắt đầu', style: WayFloTypography.button),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class RouteModeBar extends StatelessWidget {
  const RouteModeBar({super.key, required this.controller});

  final RouteController controller;

  @override
  Widget build(BuildContext context) {
    final error = controller.modeError;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final mode in RouteMode.values) ...[
                if (mode != RouteMode.values.first) const SizedBox(width: 6),
                Expanded(
                  child: _RouteModeButton(
                    mode: mode,
                    selected: controller.mode == mode,
                    available: controller.isModeAvailable(mode),
                    busy: controller.switchingTo == mode,
                    onTap: () => controller.switchMode(mode),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              error,
              style: WayFloTypography.caption.copyWith(color: NavColors.red),
            ),
          ),
      ],
    );
  }
}

class _RouteModeButton extends StatelessWidget {
  const _RouteModeButton({
    required this.mode,
    required this.selected,
    required this.available,
    required this.busy,
    required this.onTap,
  });

  final RouteMode mode;
  final bool selected;
  final bool available;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = selected ? WayFloTokens.textInverse : NavColors.ink;
    final button = Material(
      color: selected ? NavColors.blue : NavColors.tint,
      borderRadius: WayFloTokens.radiusControl,
      child: InkWell(
        key: ValueKey('route-mode-${mode.code}'),
        onTap: available ? onTap : null,
        borderRadius: WayFloTokens.radiusControl,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 22,
                child: busy
                    ? Center(
                        child: SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: ink,
                          ),
                        ),
                      )
                    : Icon(mode.icon, size: 22, color: ink),
              ),
              const SizedBox(height: 4),
              Text(
                mode.label,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: WayFloTypography.caption.copyWith(
                  color: ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (!available)
                Text(
                  'Không có đường',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WayFloTypography.caption.copyWith(
                    color: NavColors.muted,
                    fontSize: 11,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      enabled: available,
      inMutuallyExclusiveGroup: true,
      child: available
          ? button
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {},
              child: Opacity(opacity: 0.45, child: button),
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
            style: WayFloTypography.body.copyWith(color: NavColors.ink),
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
              if (showInstruction) ...[
                const Center(
                  child: AppSheetHandle(height: WayFloTokens.space20),
                ),
              ],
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
              if (showInstruction && controller.stepCount > 1)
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
              if (showInstruction)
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
