import 'package:wayflo_mobile/core/widgets/wayflo_overlays.dart';
import 'package:wayflo_mobile/core/widgets/trimmed_input.dart';
import 'package:wayflo_mobile/core/widgets/continuous_page_background.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/core/widgets/liquid_glass_surface.dart';
import 'package:wayflo_mobile/core/analytics/view_source.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_network_image.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_models.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_source.dart';
import 'package:wayflo_mobile/features/assistant/presentation/markdown_text.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
import '../data/visit_plan_models.dart';
import '../data/visit_plan_source.dart';

/// A stable workspace for one backend-owned visit, independent of chat message age.
class VisitPlanPage extends StatefulWidget {
  const VisitPlanPage({
    super.key,
    required this.planId,
    this.proposalId,
    this.source,
    this.assistant,
    this.onOpenMap,
  });
  final String planId;
  final String? proposalId;
  final VisitPlanSource? source;
  final AssistantSource? assistant;
  final Future<void> Function(VisitPlan plan, VisitStop? stop, bool directions)?
  onOpenMap;

  /// Resolves a pre-populated route when the visitor's starting point is already
  /// known (either the last stop they reached/finished, or the plan's known origin).
  static PreparedRoute? preparedRouteFor(
    VisitPlan plan, {
    VisitStop? stop,
    bool directions = false,
    bool returning = false,
  }) => _VisitPlanPageState.preparedRouteFor(
    plan,
    stop: stop,
    directions: directions,
    returning: returning,
  );

  @override
  State<VisitPlanPage> createState() => _VisitPlanPageState();
}

class _VisitPlanPageState extends State<VisitPlanPage> {
  late final VisitPlanSource _source =
      widget.source ?? ApiVisitPlanSource(AppDependencies.dioClient.dio);
  VisitPlan? _plan;
  String? _error;
  bool _busy = false;
  bool _stale = false;
  int _operationSequence = 0;
  final String _operationSession = DateTime.now().microsecondsSinceEpoch
      .toString();

  @override
  void initState() {
    super.initState();
    unawaited(_load(initial: true));
  }

  Future<void> _load({bool initial = false}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final plan = await _source.get(widget.planId);
      if (!mounted) return;
      setState(() {
        _plan = plan;
        _stale = false;
      });
      if (initial && widget.proposalId != null) {
        try {
          final proposal = await _source.proposal(
            widget.planId,
            widget.proposalId!,
          );
          if (mounted) await _showPreview(proposal);
        } catch (_) {
          if (mounted) {
            AppTopNotification.showInfo(
              context,
              'Đề xuất cũ không còn áp dụng được. Bạn đang xem lộ trình hiện tại.',
            );
          }
        }
      }
    } catch (error) {
      _fail(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _fail(Object error) {
    if (!mounted) return;
    setState(() {
      _error = error is AppException
          ? error.message
          : 'Chưa xử lý được. Kế hoạch chưa thay đổi, hãy tải lại.';
      _stale = true;
    });
  }

  Future<void> _edit(Map<String, dynamic> operation) async {
    if (_busy || _stale || _plan == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final proposal = await _source.preview(
        _plan!.id,
        _plan!.version,
        operation,
      );
      if (!mounted) return;
      if (operation['type'] == 'PIN') {
        final updated = await _source.commit(widget.planId, proposal.id);
        if (!mounted) return;
        setState(() => _plan = updated);
        AppTopNotification.showSuccess(
          context,
          operation['pinned'] == true
              ? 'Đã giữ địa điểm này. Trợ lý sẽ không tự đổi hoặc bỏ.'
              : 'Đã bỏ giữ địa điểm. Bạn có thể đổi hoặc bỏ điểm này.',
        );
      } else {
        await _showPreview(proposal);
      }
    } catch (error) {
      _fail(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showPreview(VisitProposal proposal) async {
    if (!mounted) return;
    // Waiting for a decision is not a network operation (also respects reduced-motion users).
    setState(() => _busy = false);
    final apply = await showWayFloGlassSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => VisitProposalSheet(proposal: proposal),
    );
    if (apply != true || !mounted) return;
    setState(() => _busy = true);
    // A network retry uses the same immutable proposal ID; never rebuild a different edit silently.
    try {
      final updated = await _source.commit(widget.planId, proposal.id);
      if (mounted) {
        setState(() {
          _plan = updated;
          _error = null;
          _stale = false;
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      final retry = await showDialog<bool>(
        context: context,
        barrierColor: WayFloTokens.scrim,
        builder: (context) => WayFloGlassDialog(
          title: const Text('Chưa xác nhận được thay đổi'),
          content: Text(
            error is AppException
                ? error.message
                : 'Kết nối bị gián đoạn. Thử xác nhận lại cùng đề xuất hoặc tải lại kế hoạch.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Tải lại'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Thử lại'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      setState(() => _busy = true);
      if (retry == true) {
        try {
          final plan = await _source.commit(widget.planId, proposal.id);
          if (mounted) setState(() => _plan = plan);
        } catch (again) {
          _fail(again);
        }
      } else {
        final plan = await _source.get(widget.planId);
        if (mounted) setState(() => _plan = plan);
      }
    }
  }

  Future<void> _progress(String action, {VisitStop? stop}) async {
    if (_busy || _stale || _plan == null) return;
    final operationId = '$_operationSession-${++_operationSequence}';
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final updated = await _source.progress(
        _plan!.id,
        _plan!.version,
        operationId,
        action,
        stopId: stop?.id,
      );
      if (mounted) setState(() => _plan = updated);
    } catch (error) {
      _fail(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _duration(VisitStop stop) async {
    final minutes = await showWayFloGlassSheet<int>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bạn muốn ghé ${stop.title} bao lâu?',
                style: WayFloTypography.title3,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final value in {
                    15,
                    30,
                    45,
                    60,
                    90,
                    stop.minutes,
                    stop.minutes + 15,
                  }.where((v) => v <= 240).toList()..sort())
                    ChoiceChip(
                      label: Text('$value phút'),
                      selected: value == stop.minutes,
                      onSelected: (_) => Navigator.pop(context, value),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Bước tiếp theo chỉ là xem trước. Chưa thay đổi kế hoạch.',
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
    if (minutes != null) {
      await _edit({'type': 'RESIZE', 'stopId': stop.id, 'minutes': minutes});
    }
  }

  Future<void> _replace(VisitStop stop) async {
    final selected = await showWayFloGlassSheet<VisitStop>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) =>
          _ReplacementSheet(source: _source, planId: widget.planId, stop: stop),
    );
    if (selected != null && mounted) {
      await _edit({
        'type': 'REPLACE',
        'stopId': stop.id,
        'poiId': selected.poiId,
      });
    }
  }

  Future<void> _more(VisitStop stop) async {
    final choice = await showWayFloGlassSheet<String>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text(stop.title, style: WayFloTypography.headline)),
            for (final (value, icon, text) in [
              (
                'PIN',
                Icons.push_pin_outlined,
                stop.pinned
                    ? 'Bỏ giữ địa điểm này'
                    : 'Giữ địa điểm · không tự đổi hoặc bỏ',
              ),
              ('MORE', Icons.more_time_rounded, 'Ở thêm 15 phút'),
              (
                'FIT',
                Icons.auto_fix_high_outlined,
                'Ở thêm 15 phút · bớt điểm gợi ý nếu cần',
              ),
              ('UP', Icons.arrow_upward, 'Đưa lên'),
              ('DOWN', Icons.arrow_downward, 'Đưa xuống'),
              ('REMOVE', Icons.remove_circle_outline, 'Bỏ điểm này'),
            ])
              ListTile(
                leading: Icon(icon),
                title: Text(text),
                onTap: () => Navigator.pop(context, value),
              ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    final operation = <String, dynamic>{'stopId': stop.id};
    switch (choice) {
      case 'PIN':
        operation.addAll({'type': 'PIN', 'pinned': !stop.pinned});
      case 'MORE':
      case 'FIT':
        operation.addAll({
          'type': choice == 'FIT' ? 'RESIZE_FIT' : 'RESIZE',
          'minutes': stop.minutes + 15,
        });
      case 'UP':
      case 'DOWN':
        operation.addAll({'type': 'MOVE', 'direction': choice});
      case 'REMOVE':
        operation['type'] = 'REMOVE';
    }
    await _edit(operation);
  }

  Future<void> _ask() async {
    final text = await showWayFloGlassSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _AskSheet(),
    );
    if (text == null || !mounted || _plan == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final answer = await (widget.assistant ?? AppDependencies.assistant).chat(
        text,
        conversationId: _plan!.conversationId,
        context: AssistantContext(
          buildingId: _plan!.buildingId,
          routeMode: _plan!.mode.code,
        ),
      );
      if (!mounted) return;
      final card = answer.cards.whereType<AssistantItineraryCard>().firstOrNull;
      if (card?.proposalId != null) {
        final proposal = await _source.proposal(_plan!.id, card!.proposalId!);
        if (mounted) await _showPreview(proposal);
      } else {
        await showDialog<void>(
          context: context,
          barrierColor: WayFloTokens.scrim,
          builder: (context) => WayFloGlassDialog(
            title: const Text('Trợ lý Wayflo'),
            content: SingleChildScrollView(
              child: MarkdownText(
                answer.reply,
                style:
                    Theme.of(context).textTheme.bodyMedium ?? const TextStyle(),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Đã hiểu'),
              ),
            ],
          ),
        );
      }
    } catch (error) {
      _fail(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static PreparedRoute? preparedRouteFor(
    VisitPlan plan, {
    VisitStop? stop,
    bool directions = false,
    bool returning = false,
  }) {
    final RouteDestination? destination = returning && plan.returnTo != null
        ? RouteDestination(
            name:
                plan.json['returnLabel']?.toString().trim().isNotEmpty == true
                ? plan.json['returnLabel'].toString().trim()
                : 'Điểm quay về',
            to: plan.returnTo,
          )
        : directions && stop != null
        ? RouteDestination(
            poiId: stop.poiId,
            name: stop.title,
            floorTitle: stop.floor,
          )
        : null;
    if (destination == null) return null;

    VisitStop? lastVisited;
    for (final candidate in plan.stops) {
      if (stop != null && candidate.id == stop.id) break;
      final state = plan.stopStatus(candidate.id);
      if (state == 'DONE' || state == 'ARRIVED') {
        lastVisited = candidate;
      }
    }
    if (lastVisited != null && lastVisited.poiId != stop?.poiId) {
      return PreparedRoute(
        destination: destination,
        start: StartPoint(
          endpoint: PoiEndpoint(lastVisited.poiId),
          title: lastVisited.title,
          subtitle: lastVisited.floor.isEmpty ? null : lastVisited.floor,
        ),
        mode: plan.mode,
      );
    }

    if (directions && stop != null) {
      final index = plan.stops.indexWhere((s) => s.id == stop.id);
      final walkFrom = stop.walkFrom;
      if (walkFrom != null && (index > 0 || plan.hasStart)) {
        return PreparedRoute(
          destination: destination,
          start: StartPoint(
            endpoint: walkFrom,
            title: stop.walkFromLabel ?? 'Điểm bạn đang đứng',
          ),
          mode: plan.mode,
        );
      }
    }
    return null;
  }

  Future<void> _openMap({
    VisitStop? stop,
    bool directions = false,
    bool returning = false,
  }) async {
    if (_plan == null || _busy || _stale) return;
    final plan = _plan!;
    if (widget.onOpenMap != null) {
      await widget.onOpenMap!(plan, stop, directions);
      return;
    }
    setState(() => _busy = true);
    try {
      final response = await AppDependencies.dioClient.dio
          .get<Map<String, dynamic>>('/api/v1/buildings/${plan.buildingId}');
      final building = BuildingModel.fromJson(visitMap(response.data?['data']));
      if (!mounted) return;
      final prepared = VisitPlanPage.preparedRouteFor(
        plan,
        stop: stop,
        directions: directions,
        returning: returning,
      );
      // This opens the existing route setup/overview, never marks a stop arrived automatically.
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => Building3DPage(
            building: building,
            initialPoiId: stop?.poiId,
            openedFrom: ViewSource.assistant,
            preparedRoute: prepared,
            initialRouteDestination: prepared != null
                ? null
                : returning && plan.returnTo != null
                ? RouteDestination(name: 'Điểm quay về', to: plan.returnTo)
                : directions && stop != null
                ? RouteDestination(
                    poiId: stop.poiId,
                    name: stop.title,
                    floorTitle: stop.floor,
                  )
                : null,
            openDirectionsToInitialPoi:
                prepared == null && directions && stop != null,
            defaultRouteMode: plan.mode,
            journeyTitle: 'Lộ trình của bạn',
          ),
        ),
      );
    } catch (error) {
      _fail(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = _plan;
    final editable = !_busy && !_stale && plan != null && !plan.finished;
    return ContinuousPageBackground(
      force: true,
      child: Scaffold(
        backgroundColor: WayFloTokens.transparent,
        appBar: AppBar(
          leading: const AppBackButton(),
          titleSpacing: 0,
          title: const Text(
            'Lộ trình của bạn',
            style: WayFloTypography.title2,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actionsPadding: const EdgeInsets.only(right: WayFloTokens.space8),
          actions: [
            _PlanGlassAction(
              tooltip: 'Tải lại kế hoạch',
              onPressed: _busy ? null : _load,
              icon: Icons.refresh_rounded,
            ),
            const SizedBox(width: WayFloTokens.space8),
            if (plan != null)
              PopupMenuButton<String>(
                tooltip: 'Tùy chọn buổi đi',
                padding: EdgeInsets.zero,
                icon: const _PlanGlassIcon(icon: Icons.more_vert),
                enabled: !_busy,
                onSelected: (value) async {
                  if (value == 'DELETE') {
                    final yes = await showDialog<bool>(
                      context: context,
                      barrierColor: WayFloTokens.scrim,
                      builder: (context) => WayFloGlassDialog(
                        destructiveAction: true,
                        title: const Text('Xóa buổi đi?'),
                        content: const Text('Lịch sử trò chuyện không bị xóa.'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Giữ lại'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text('Xóa'),
                          ),
                        ],
                      ),
                    );
                    if (yes == true) {
                      try {
                        await _source.delete(plan.id);
                        if (context.mounted) Navigator.pop(context);
                      } catch (error) {
                        _fail(error);
                      }
                    }
                  } else {
                    await _progress(value);
                  }
                },
                itemBuilder: (_) => [
                  if (plan.active)
                    const PopupMenuItem(
                      value: 'PAUSE',
                      child: Text('Tạm dừng'),
                    ),
                  if (plan.active || plan.status == 'PAUSED')
                    const PopupMenuItem(
                      value: 'FINISH',
                      child: Text('Kết thúc buổi đi'),
                    ),
                  const PopupMenuItem(
                    value: 'DELETE',
                    child: Text('Xóa buổi đi'),
                  ),
                ],
              ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              if (_busy) const LinearProgressIndicator(minHeight: 2),
              if (_error != null)
                Column(
                  children: [
                    AppNotificationCard(
                      message: _error!,
                      type: AppNotificationType.error,
                    ),
                    TextButton(
                      onPressed: _busy ? null : _load,
                      child: const Text('Tải lại'),
                    ),
                  ],
                ),
              if (plan == null)
                Expanded(
                  child: Center(
                    child: _busy
                        ? const CircularProgressIndicator.adaptive()
                        : const Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'Chưa mở được buổi đi. Hãy tải lại hoặc tạo lịch trình mới trong Trợ lý.',
                            ),
                          ),
                  ),
                ),
              if (plan != null) ...[
                Expanded(
                  child: WayFloRefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        _summary(plan),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Lịch trình',
                                style: WayFloTypography.title3,
                              ),
                            ),
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                backgroundColor: WayFloTokens.glassSurface,
                                foregroundColor: WayFloTokens.brandBlue,
                                shape: const RoundedRectangleBorder(
                                  borderRadius: WayFloTokens.radiusControl,
                                ),
                                minimumSize: const Size(
                                  0,
                                  WayFloTokens.minimumTouchTarget,
                                ),
                              ),
                              onPressed: !_busy && !_stale
                                  ? () => _openMap()
                                  : null,
                              icon: const Icon(Icons.map_outlined),
                              label: const Text('Bản đồ'),
                            ),
                          ],
                        ),
                        if (plan.status == 'PAUSED')
                          const _Notice(
                            'Buổi đi đang tạm dừng. Tiếp tục khi bạn sẵn sàng.',
                          ),
                        if (plan.finished)
                          const _Notice(
                            'Buổi đi đã kết thúc. Đây là kế hoạch và tiến độ đã lưu.',
                          ),
                        if (plan.active) _execution(plan),
                        for (final stop in plan.stops)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _timelineStop(
                              plan,
                              stop,
                              editable && !plan.protected(stop),
                            ),
                          ),
                        if (plan.hasReturn)
                          _panel(
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(
                                Icons.flag_outlined,
                                color: WayFloTokens.brandBlue,
                              ),
                              title: Text(
                                'Quay về · ${plan.json['returnLabel'] ?? 'Điểm xuất phát'}',
                              ),
                              subtitle: Text(
                                plan.returnAt == '—'
                                    ? 'Chưa xác minh được đường về'
                                    : 'Dự kiến ${plan.returnAt}',
                              ),
                              trailing:
                                  plan.active &&
                                      plan.next == null &&
                                      plan.returnAt != '—'
                                  ? IconButton(
                                      tooltip: 'Mở đường quay về',
                                      onPressed: _busy
                                          ? null
                                          : () => _openMap(returning: true),
                                      icon: const Icon(Icons.directions),
                                    )
                                  : null,
                            ),
                          ),
                        if (plan.canReturn && !plan.finished)
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Quay về điểm xuất phát'),
                            subtitle: const Text(
                              'Tính cả chặng về trong thời gian của bạn',
                            ),
                            value: plan.hasReturn,
                            onChanged: editable
                                ? (value) => _edit({
                                    'type': 'RETURN_TO_START',
                                    'enabled': value,
                                  })
                                : null,
                          ),
                        const SizedBox(height: 8),
                        const Text(
                          'Thời gian là ước tính theo bản đồ và thời lượng ghé. Tiến độ do bạn xác nhận, không theo dõi vị trí liên tục.',
                          style: WayFloTypography.caption,
                        ),
                      ],
                    ),
                  ),
                ),
                _footer(plan, editable),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _summary(VisitPlan plan) => _panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.schedule, color: WayFloTokens.brandBlue),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (plan.day() case final day?) ...[
                    Text(
                      '$day · bắt đầu ${plan.start}',
                      style: WayFloTypography.subheadline,
                    ),
                    const SizedBox(height: 2),
                  ],
                  Text(
                    plan.hasReturn
                        ? 'Về điểm xuất phát ~${plan.returnAt}'
                        : 'Kết thúc khoảng ${plan.end}',
                    style: WayFloTypography.title3,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Trước ${plan.returnBy} · Chừa ${plan.buffer} phút dự phòng',
                    style: WayFloTypography.caption,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            _tag(Icons.directions_walk, '${plan.walking} phút đi bộ'),
            _tag(Icons.route, '${plan.stops.length} điểm'),
            _tag(Icons.accessible_forward, plan.mode.label),
          ],
        ),
        if (plan.flex != null && plan.feasible && plan.hasStart)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              'Còn ${plan.flex!.clamp(0, 720)} phút thư thả ngoài thời gian dự phòng.',
              style: WayFloTypography.subheadline,
            ),
          ),
        for (final warning in plan.warnings)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: _Notice(warning),
          ),
      ],
    ),
  );

  Widget _execution(VisitPlan plan) {
    final current = plan.next;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: _panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('BÂY GIỜ', style: WayFloTypography.caption),
            const SizedBox(height: 6),
            Text(
              current?.title ?? 'Bạn đã ghé xong các điểm',
              style: WayFloTypography.title3,
            ),
            if (current != null) ...[
              Text(
                plan.stopStatus(current.id) == 'ARRIVED'
                    ? 'Bạn đã xác nhận đang ở đây'
                    : 'Điểm tiếp theo · ${current.floor}',
                style: WayFloTypography.subheadline,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  FilledButton.icon(
                    onPressed: _busy || _stale
                        ? null
                        : () => _openMap(stop: current, directions: true),
                    icon: const Icon(Icons.directions_outlined),
                    label: const Text('Chỉ đường'),
                  ),
                  OutlinedButton(
                    onPressed: _busy || _stale
                        ? null
                        : () => _progress(
                            plan.stopStatus(current.id) == 'ARRIVED'
                                ? 'DONE'
                                : 'ARRIVE',
                            stop: current,
                          ),
                    child: Text(
                      plan.stopStatus(current.id) == 'ARRIVED'
                          ? 'Xong, đi tiếp'
                          : 'Đã đến',
                    ),
                  ),
                  TextButton(
                    onPressed: _busy || _stale
                        ? null
                        : () => _progress('SKIP', stop: current),
                    child: const Text('Bỏ qua'),
                  ),
                ],
              ),
            ] else
              const Text(
                'Bạn có thể mở chặng quay về bên dưới hoặc kết thúc buổi đi.',
              ),
          ],
        ),
      ),
    );
  }

  Widget _timelineStop(VisitPlan plan, VisitStop stop, bool editable) =>
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 45,
              child: Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  stop.arrive,
                  style: WayFloTypography.caption.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 24,
              child: Column(
                children: [
                  const SizedBox(height: 14),
                  CircleAvatar(
                    radius: 11,
                    backgroundColor: WayFloTokens.actionBlue,
                    child: Text(
                      '${plan.stops.indexWhere((s) => s.id == stop.id) + 1}',
                      style: WayFloTypography.caption.copyWith(
                        color: WayFloTokens.textInverse,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      width: 2,
                      color: WayFloTokens.actionBlue.withValues(alpha: .3),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _stopCard(plan, stop, editable),
                  if (stop.walkMinutes != null && stop.walkMinutes! > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: WayFloTokens.bgTint,
                          borderRadius: WayFloTokens.radiusControl,
                        ),
                        child: Text(
                          '↳ ${stop.walkMinutes} phút đi bộ tới đây',
                          style: WayFloTypography.caption,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _stopCard(VisitPlan plan, VisitStop stop, bool editable) {
    final state = plan.stopStatus(stop.id);
    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _placeImage(stop),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(stop.title, style: WayFloTypography.headline),
                    Text(
                      '${stop.floor} · ${stop.minutes} phút',
                      style: WayFloTypography.subheadline.copyWith(
                        color: WayFloTokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (editable)
                IconButton(
                  tooltip: 'Tùy chỉnh ${stop.title}',
                  onPressed: () => _more(stop),
                  icon: const Icon(Icons.more_horiz),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (stop.pinned || stop.suggested)
                _tag(
                  stop.pinned
                      ? Icons.push_pin
                      : stop.suggested
                      ? Icons.auto_awesome_outlined
                      : Icons.person_outline,
                  stop.pinned
                      ? 'Giữ địa điểm'
                      : stop.suggested
                      ? 'Gợi ý thêm'
                      : 'Bạn chọn',
                ),
              if (state != 'PENDING')
                _tag(Icons.check_circle_outline, switch (state) {
                  'ARRIVED' => 'Đang ghé',
                  'DONE' => 'Đã xong',
                  _ => 'Đã bỏ qua',
                }),
              if (stop.paired) _tag(Icons.people_outline, 'Hoạt động cùng lúc'),
            ],
          ),
          if (editable)
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed: stop.pinned ? null : () => _replace(stop),
                  icon: const Icon(Icons.swap_horiz, size: 18),
                  label: const Text('Đổi nơi'),
                ),
                TextButton.icon(
                  onPressed: () => _duration(stop),
                  icon: const Icon(Icons.schedule, size: 18),
                  label: const Text('Thời lượng'),
                ),
              ],
            ),
          if (!stop.routeKnown)
            const Text(
              'Chặng tới đây chưa được xác minh',
              style: WayFloTypography.caption,
            ),
        ],
      ),
    );
  }

  Widget _footer(VisitPlan plan, bool editable) => LiquidGlassSurface(
    borderRadius: WayFloTokens.radiusSheet,
    tint: WayFloTokens.glassTint,
    shadow: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!plan.finished && !plan.active)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: editable && plan.feasible
                    ? () => _progress(
                        plan.status == 'PAUSED' ? 'RESUME' : 'START',
                      )
                    : null,
                icon: const Icon(Icons.play_arrow),
                label: Text(
                  plan.status == 'PAUSED'
                      ? 'Tiếp tục buổi đi'
                      : 'Bắt đầu buổi đi',
                ),
              ),
            ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            children: [
              if (!plan.finished)
                TextButton.icon(
                  onPressed: editable ? _ask : null,
                  icon: const Icon(Icons.auto_awesome_outlined),
                  label: const Text('Hỏi trợ lý'),
                ),
              if (plan.canUndo && !plan.finished)
                TextButton.icon(
                  onPressed: editable ? () => _edit({'type': 'UNDO'}) : null,
                  icon: const Icon(Icons.undo),
                  label: const Text('Hoàn tác'),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

Widget _panel({required Widget child}) => Container(
  padding: const EdgeInsets.all(WayFloTokens.space16),
  decoration: BoxDecoration(
    color: WayFloTokens.glassSurface,
    borderRadius: WayFloTokens.radiusCard,
    border: Border.all(color: WayFloTokens.borderSubtle),
    boxShadow: WayFloTokens.shadowSoft,
  ),
  child: child,
);

Widget _placeImage(VisitStop stop) {
  final icon = switch (stop.json['activity']) {
    'DRINK' => Icons.local_cafe_outlined,
    'MEAL' || 'LIGHT_FOOD' => Icons.restaurant_outlined,
    'SHOP' => Icons.shopping_bag_outlined,
    _ => Icons.place_outlined,
  };
  final fallback = Container(
    color: WayFloTokens.bgTint,
    child: Icon(icon, color: WayFloTokens.actionBlue),
  );
  return ClipRRect(
    borderRadius: BorderRadius.circular(10),
    child: SizedBox(
      width: 48,
      height: 52,
      child: stop.imageUrl == null
          ? fallback
          : WayFloNetworkImage(
              stop.imageUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, error, stack) => fallback,
            ),
    ),
  );
}

Widget _tag(IconData icon, String text) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    Icon(icon, size: 16, color: WayFloTokens.actionBlue),
    const SizedBox(width: 4),
    Flexible(
      child: Text(
        text,
        style: WayFloTypography.footnote.copyWith(
          color: WayFloTokens.textSecondary,
        ),
      ),
    ),
  ],
);

class _Notice extends StatelessWidget {
  const _Notice(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Icon(
        Icons.info_outline,
        size: 18,
        color: WayFloTokens.textSecondary,
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          text,
          style: WayFloTypography.footnote.copyWith(
            color: WayFloTokens.textSecondary,
          ),
        ),
      ),
    ],
  );
}

class VisitProposalSheet extends StatelessWidget {
  const VisitProposalSheet({super.key, required this.proposal});
  final VisitProposal proposal;

  List<Map<String, dynamic>> get _changes =>
      proposal.changes.where((c) => c['kind'] != 'TIME').toList();

  String get heading {
    final parts = [
      for (final change in _changes) _summary(change),
    ].whereType<String>().toList();
    if (parts.isEmpty) return 'Xem lại lộ trình';
    if (parts.length <= 2) return parts.join(', ');
    return '${parts.take(2).join(', ')} và ${parts.length - 2} thay đổi khác';
  }

  static String? _summary(Map<String, dynamic> change) {
    final title = change['title'] as String? ?? '';
    final before = change['before'], after = change['after'];
    return switch (change['kind']) {
      'REPLACED' => 'Đổi $title → $after',
      'ADDED' => 'Thêm $title',
      'REMOVED' => 'Bỏ $title',
      'DURATION' when before is num && after is num =>
        after > before
            ? '$title: ở thêm ${after - before} phút'
            : '$title: bớt ${before - after} phút',
      'PIN' => after == true ? 'Giữ cố định $title' : 'Bỏ giữ cố định $title',
      'RETURN' => 'Đổi chặng quay về',
      _ => null,
    };
  }

  String? _badge(String stopId) {
    for (final change in _changes) {
      if (change['stopId'] != stopId) continue;
      return switch (change['kind']) {
        'ADDED' => 'Mới',
        'REPLACED' => 'Đổi chỗ',
        'DURATION' => 'Đổi thời lượng',
        _ => null,
      };
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final after = proposal.candidate;
    final removed = [
      for (final change in _changes)
        if (change['kind'] == 'REMOVED') change['title'] as String? ?? '',
    ];
    final beforeEnd = visitClock(proposal.before['endAt'] as String?);
    final beforeWalk = proposal.before['walkMinutes'];
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(child: Text(heading, style: WayFloTypography.title2)),
              ],
            ),
            const Text(
              'Lộ trình chỉ đổi khi bạn bấm “Áp dụng thay đổi”.',
              style: WayFloTypography.subheadline,
            ),
            const SizedBox(height: 18),
            const Text(
              'Lộ trình sau khi đổi',
              style: WayFloTypography.headline,
            ),
            const SizedBox(height: 8),
            for (final stop in after.stops) _stop(stop, _badge(stop.id)),
            if (removed.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Bỏ khỏi lộ trình: ${removed.join(', ')}',
                  style: WayFloTypography.subheadline.copyWith(
                    decoration: TextDecoration.lineThrough,
                    color: WayFloTokens.textSecondary,
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Text(
              [
                after.hasReturn
                    ? 'Về điểm xuất phát ~${after.returnAt}'
                    : 'Kết thúc ${after.end}'
                          '${beforeEnd != after.end ? ' (trước: $beforeEnd)' : ''}',
                'Đi bộ ${after.walking} phút'
                    '${beforeWalk != null && beforeWalk != after.walking ? ' (trước: $beforeWalk)' : ''}',
              ].join(' · '),
              style: WayFloTypography.subheadline,
            ),
            if (proposal.canApply && after.hasStart && after.feasible)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE3F5EC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '✓ Kịp trước ${after.returnBy} · còn ${after.buffer} phút dự phòng',
                    style: WayFloTypography.subheadline,
                  ),
                ),
              ),
            for (final warning in after.warnings)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: _Notice(warning),
              ),
            const SizedBox(height: 20),
            if (!proposal.canApply)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'Chưa áp dụng được vì lộ trình mới còn vướng giờ. Giữ lộ trình cũ rồi thử bớt thời lượng hoặc bỏ một điểm.',
                ),
              ),
            FilledButton(
              onPressed: proposal.canApply
                  ? () => Navigator.pop(context, true)
                  : null,
              child: const Text('Áp dụng thay đổi'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Giữ lộ trình cũ'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stop(VisitStop stop, String? badge) => Container(
    margin: const EdgeInsets.only(bottom: 6),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: badge != null ? WayFloTokens.bgTint : null,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      children: [
        SizedBox(
          width: 92,
          child: Text(
            '${stop.arrive}–${stop.leave}',
            style: WayFloTypography.caption,
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(stop.title, style: WayFloTypography.body),
              Text(
                [
                  if (stop.floor.isNotEmpty) stop.floor,
                  '${stop.minutes} phút',
                ].join(' · '),
                style: WayFloTypography.caption,
              ),
            ],
          ),
        ),
        if (badge != null)
          Text(
            badge,
            style: WayFloTypography.caption.copyWith(
              color: WayFloTokens.actionBlue,
            ),
          ),
      ],
    ),
  );
}

class _ReplacementSheet extends StatefulWidget {
  const _ReplacementSheet({
    required this.source,
    required this.planId,
    required this.stop,
  });
  final VisitPlanSource source;
  final String planId;
  final VisitStop stop;
  @override
  State<_ReplacementSheet> createState() => _ReplacementSheetState();
}

class _ReplacementSheetState extends State<_ReplacementSheet> {
  late Future<List<VisitStop>> _future = widget.source.alternatives(
    widget.planId,
    widget.stop.id,
  );
  String _query = '';
  @override
  Widget build(BuildContext context) => SizedBox(
    height: MediaQuery.sizeOf(context).height * .78,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Đổi ${widget.stop.title}', style: WayFloTypography.title3),
          const SizedBox(height: 8),
          const Text(
            'Chọn một nơi bên dưới. Giờ ghé mới sẽ được tính trước khi bạn xác nhận.',
            style: WayFloTypography.subheadline,
          ),
          const SizedBox(height: 12),
          TrimmedInput(
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Tìm địa điểm',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: FutureBuilder<List<VisitStop>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator.adaptive(),
                  );
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Chưa tải được địa điểm thay thế.'),
                        TextButton(
                          onPressed: () => setState(
                            () => _future = widget.source.alternatives(
                              widget.planId,
                              widget.stop.id,
                            ),
                          ),
                          child: const Text('Thử lại'),
                        ),
                      ],
                    ),
                  );
                }
                final places = (snapshot.data ?? [])
                    .where((p) => p.title.toLowerCase().contains(_query))
                    .toList();
                if (places.isEmpty) {
                  return const Center(
                    child: Text(
                      'Không có địa điểm phù hợp giờ mở cửa và thời gian còn lại.',
                    ),
                  );
                }
                return ListView.separated(
                  itemCount: places.length,
                  separatorBuilder: (_, index) => const Divider(),
                  itemBuilder: (context, i) {
                    final place = places[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: _placeImage(place),
                      title: Text(place.title),
                      subtitle: Text(
                        '${place.floor} · ${place.minutes} phút · ghé ${place.arrive}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.pop(context, place),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}

class _AskSheet extends StatefulWidget {
  const _AskSheet();
  @override
  State<_AskSheet> createState() => _AskSheetState();
}

class _AskSheetState extends State<_AskSheet> {
  final text = TextEditingController();
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      0,
      20,
      MediaQuery.viewInsetsOf(context).bottom + 20,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Bạn muốn đổi điều gì?', style: WayFloTypography.title3),
        const SizedBox(height: 12),
        TrimmedInput(
          child: TextField(
            controller: text,
            autofocus: true,
            minLines: 2,
            maxLines: 4,
            maxLength: 1000,
            decoration: const InputDecoration(
              hintText:
                  'Ví dụ: giữ quán cà phê, đổi điểm mua sắm thành nhà sách',
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: text.text.trim().isEmpty
              ? null
              : () => Navigator.pop(context, text.text.trim()),
          child: const Text('Nhờ trợ lý đề xuất'),
        ),
      ],
    ),
  );
}

/// Visual-only toolbar surface; navigation callbacks remain owned by the page.
class _PlanGlassIcon extends StatelessWidget {
  const _PlanGlassIcon({required this.icon});
  final IconData icon;
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: WayFloTokens.minimumTouchTarget,
    child: LiquidGlassSurface(
      borderRadius: BorderRadius.circular(WayFloTokens.minimumTouchTarget / 2),
      tint: WayFloTokens.glassTint,
      boxShadow: WayFloTokens.shadowControl,
      child: Icon(
        icon,
        size: WayFloTokens.space24,
        color: WayFloTokens.brandBlue,
      ),
    ),
  );
}

class _PlanGlassAction extends StatelessWidget {
  const _PlanGlassAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox.square(
      dimension: WayFloTokens.minimumTouchTarget,
      child: LiquidGlassSurface(
        borderRadius: BorderRadius.circular(
          WayFloTokens.minimumTouchTarget / 2,
        ),
        tint: WayFloTokens.glassTint,
        boxShadow: WayFloTokens.shadowControl,
        child: Material(
          type: MaterialType.transparency,
          child: IconButton(
            tooltip: tooltip,
            onPressed: onPressed,
            style: IconButton.styleFrom(
              foregroundColor: WayFloTokens.brandBlue,
              shape: const CircleBorder(),
              padding: EdgeInsets.zero,
            ),
            icon: Icon(icon, size: WayFloTokens.space24),
          ),
        ),
      ),
    ),
  );
}
