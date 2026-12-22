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

  final ScrollController _scroll = ScrollController();
  final GlobalKey _currentKey = GlobalKey();
  final Set<String> _expanded = {};
  bool _showInfo = false;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    unawaited(_load(initial: true));
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  /// Re-renders once a minute so the countdown / lateness stays fresh.
  void _syncTicker(VisitPlan plan) {
    if (plan.active) {
      _ticker ??= Timer.periodic(const Duration(minutes: 1), (_) {
        if (mounted) setState(() {});
      });
    } else {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  /// Brings the current stop to roughly the upper third of the screen.
  void _scrollToCurrent() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _currentKey.currentContext;
      if (!mounted || ctx == null) return;
      Scrollable.ensureVisible(ctx, alignment: .3, duration: Duration.zero);
    });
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
      _syncTicker(plan);
      if (initial && plan.active) _scrollToCurrent();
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
      if (mounted) {
        setState(() => _plan = updated);
        _syncTicker(updated);
        if (updated.active) _scrollToCurrent();
      }
    } catch (error) {
      _fail(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirmSwipe(String title, String confirm) async =>
      await showDialog<bool>(
        context: context,
        barrierColor: WayFloTokens.scrim,
        builder: (context) => WayFloGlassDialog(
          title: Text(title),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Hủy'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(confirm),
            ),
          ],
        ),
      ) ??
      false;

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

  Future<void> _more(VisitStop stop, {bool current = false}) async {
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
              if (!stop.pinned)
                ('REPLACE', Icons.swap_horiz_rounded, 'Đổi sang địa điểm khác'),
              ('DURATION', Icons.schedule_rounded, 'Chỉnh thời lượng ghé'),
              if (current)
                ('SKIP', Icons.redo_rounded, 'Bỏ qua điểm này (không ghé)'),
              ('REMOVE', Icons.remove_circle_outline, 'Xóa điểm khỏi lộ trình'),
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
    switch (choice) {
      case 'REPLACE':
        return _replace(stop);
      case 'DURATION':
        return _duration(stop);
      case 'SKIP':
        return _progress('SKIP', stop: stop);
    }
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

  Future<void> _ask({String initial = ''}) async {
    final text = await showWayFloGlassSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _AskSheet(initial: initial),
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
            name: plan.json['returnLabel']?.toString().trim().isNotEmpty == true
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
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  const Text(
                                    'Lịch trình',
                                    style: WayFloTypography.title3,
                                  ),
                                  _countPill('${plan.stops.length} điểm'),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              style:
                                  OutlinedButton.styleFrom(
                                    backgroundColor: WayFloTokens.bgPrimary,
                                    foregroundColor: WayFloTokens.brandBlue,
                                    side: const BorderSide(
                                      color: WayFloTokens.lightAccent,
                                    ),
                                    shape: const RoundedRectangleBorder(
                                      borderRadius: WayFloTokens.radiusControl,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    minimumSize: const Size(
                                      0,
                                      WayFloTokens.minimumTouchTarget,
                                    ),
                                  ).copyWith(
                                    backgroundBuilder: (_, _, child) =>
                                        child ?? const SizedBox.shrink(),
                                  ),
                              onPressed: !_busy && !_stale
                                  ? () => _openMap()
                                  : null,
                              icon: const Icon(Icons.map_outlined, size: 18),
                              label: const Text('Bản đồ'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _overviewCard(plan),
                        if (plan.status == 'PAUSED')
                          const Padding(
                            padding: EdgeInsets.only(bottom: 12),
                            child: _Notice(
                              'Buổi đi đang tạm dừng. Tiếp tục khi bạn sẵn sàng.',
                            ),
                          ),
                        if (plan.finished)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 12),
                            child: _Notice(
                              'Buổi đi đã kết thúc. Đây là kế hoạch và tiến độ đã lưu.',
                            ),
                          ),
                        if (plan.stops.isNotEmpty)
                          _edgeNode(
                            time: plan.start,
                            icon: Icons.play_arrow_rounded,
                            iconBg: WayFloTokens.brandBlue,
                            iconFg: WayFloTokens.textInverse,
                            title: 'Xuất phát',
                            subtitle: plan.day(),
                            start: true,
                          ),
                        for (var i = 0; i < plan.stops.length; i++) ...[
                          if (i > 0 && (plan.stops[i].walkMinutes ?? 0) > 0)
                            _walkConnector(plan.stops[i].walkMinutes!),
                          _timelineStop(
                            plan,
                            plan.stops[i],
                            i,
                            editable && !plan.protected(plan.stops[i]),
                            isLast:
                                i == plan.stops.length - 1 && plan.hasReturn,
                          ),
                        ],
                        if (!plan.hasReturn && plan.stops.isNotEmpty)
                          _edgeNode(
                            time: plan.end,
                            icon: Icons.flag_rounded,
                            iconBg: WayFloTokens.successFill,
                            iconFg: WayFloTokens.successText,
                            title: 'Kết thúc khoảng ${plan.end}',
                            subtitle:
                                'Trước ${plan.returnBy} · Chừa ${plan.buffer} phút dự phòng',
                            start: false,
                          ),
                        if (plan.hasReturn)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: _panel(
                              child: ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: const BoxDecoration(
                                    color: WayFloTokens.selectedFill,
                                    borderRadius: WayFloTokens.radiusControl,
                                  ),
                                  child: const Icon(
                                    Icons.flag_outlined,
                                    color: WayFloTokens.brandBlue,
                                    size: 20,
                                  ),
                                ),
                                title: Text(
                                  'Quay về · ${plan.json['returnLabel'] ?? 'Điểm xuất phát'}',
                                  style: WayFloTypography.headline,
                                ),
                                subtitle: Text(
                                  plan.returnAt == '—'
                                      ? 'Chưa xác minh được đường về'
                                      : 'Dự kiến ${plan.returnAt} · Trước ${plan.returnBy}',
                                  style: WayFloTypography.footnote.copyWith(
                                    color: WayFloTokens.textSecondary,
                                  ),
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
                                        icon: const Icon(
                                          Icons.directions,
                                          color: WayFloTokens.brandBlue,
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        if (plan.canReturn && !plan.finished)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: _panel(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 4,
                              ),
                              child: SwitchListTile.adaptive(
                                contentPadding: EdgeInsets.zero,
                                title: const Text(
                                  'Quay về điểm xuất phát',
                                  style: WayFloTypography.headline,
                                ),
                                subtitle: Text(
                                  'Tính cả chặng về trong thời gian của bạn',
                                  style: WayFloTypography.caption.copyWith(
                                    color: WayFloTokens.textSecondary,
                                  ),
                                ),
                                activeTrackColor: WayFloTokens.brandBlue,
                                value: plan.hasReturn,
                                onChanged: editable
                                    ? (value) => _edit({
                                        'type': 'RETURN_TO_START',
                                        'enabled': value,
                                      })
                                    : null,
                              ),
                            ),
                          ),
                        if (plan.stops.any((s) => s.suggested))
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.auto_awesome_outlined,
                                  size: 14,
                                  color: WayFloTokens.textSecondary,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Điểm có biểu tượng này do trợ lý gợi ý thêm.',
                                    style: WayFloTypography.caption.copyWith(
                                      color: WayFloTokens.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.shield_outlined,
                              size: 15,
                              color: WayFloTokens.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Thời gian là ước tính theo bản đồ và thời lượng ghé. Tiến độ do bạn xác nhận, không theo dõi vị trí liên tục.',
                                style: WayFloTypography.caption.copyWith(
                                  color: WayFloTokens.textSecondary,
                                ),
                              ),
                            ),
                          ],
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

  static const _stopScopedWarnings = {
    'NO_WAY',
    'CLOSED',
    'AFTER_CLOSE',
    'POI_UNAVAILABLE',
    'MEAL_OUT_OF_HOURS',
  };

  /// Warnings that belong to one stop are shown on that stop's own card.
  List<String> _stopWarnings(VisitPlan plan, VisitStop stop) => [
    for (final raw in plan.json['warnings'] as List? ?? const [])
      if (raw is Map &&
          raw['name'] == stop.title &&
          _stopScopedWarnings.contains(raw['code']))
        warningText(visitMap(raw)),
  ];

  /// One header card for the schedule: progress, time left, metrics and
  /// plan-level notes. Replaces the old standalone summary card.
  Widget _overviewCard(VisitPlan plan) {
    final total = plan.stops.length;
    final done = plan.stops.where(plan.protected).length;
    final remaining = plan.stops
        .where((s) => !plan.protected(s))
        .fold<int>(0, (sum, s) => sum + s.minutes + (s.walkMinutes ?? 0));
    final allDone = plan.active && plan.next == null;
    final currentId = plan.active ? plan.next?.id : null;
    final floors = <String>[];
    for (final stop in plan.stops) {
      if (stop.floor.isNotEmpty &&
          (floors.isEmpty || floors.last != stop.floor)) {
        floors.add(stop.floor);
      }
    }
    final hasInfo = !plan.hasStart || !plan.hasReturn;
    final scoped = {
      for (final stop in plan.stops) ..._stopWarnings(plan, stop),
    };
    final general = plan.warnings
        .skip(hasInfo ? 1 : 0)
        .where((w) => !scoped.contains(w))
        .toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: _panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: allDone
                        ? WayFloTokens.successFill
                        : WayFloTokens.selectedFill,
                    borderRadius: WayFloTokens.radiusControl,
                  ),
                  child: Icon(
                    allDone ? Icons.check_circle_rounded : Icons.route_rounded,
                    color: allDone
                        ? WayFloTokens.successText
                        : WayFloTokens.brandBlue,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        allDone
                            ? 'B\u1ea1n \u0111\u00e3 gh\u00e9 xong c\u00e1c \u0111i\u1ec3m'
                            : '$done/$total \u0111i\u1ec3m \u0111\u00e3 gh\u00e9',
                        style: WayFloTypography.title3,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        allDone
                            ? 'C\u00f3 th\u1ec3 quay v\u1ec1 ho\u1eb7c k\u1ebft th\u00fac bu\u1ed5i \u0111i'
                            : 'C\u00f2n ~$remaining ph\u00fat \u00b7 d\u1ef1 ki\u1ebfn xong ${plan.end}',
                        style: WayFloTypography.footnote.copyWith(
                          color: allDone
                              ? WayFloTokens.successText
                              : WayFloTokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (hasInfo)
                  IconButton(
                    tooltip:
                        'L\u01b0u \u00fd v\u1ec1 gi\u1edd d\u1ef1 ki\u1ebfn',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => _showInfo = !_showInfo),
                    icon: Icon(
                      _showInfo
                          ? Icons.info_rounded
                          : Icons.info_outline_rounded,
                      color: WayFloTokens.brandBlue,
                    ),
                  ),
              ],
            ),
            if (total > 0) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  for (var i = 0; i < total; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    Expanded(
                      child: Container(
                        height: 6,
                        decoration: BoxDecoration(
                          color: plan.protected(plan.stops[i])
                              ? WayFloTokens.success
                              : plan.stops[i].id == currentId
                              ? WayFloTokens.brandBlue
                              : WayFloTokens.selectedFill,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _metricChip(
                  Icons.directions_walk_rounded,
                  '${plan.walking} ph\u00fat \u0111i b\u1ed9',
                ),
                _metricChip(switch (plan.mode) {
                  RouteMode.elevator => Icons.elevator_outlined,
                  RouteMode.escalator => Icons.escalator_outlined,
                  RouteMode.fastest => Icons.bolt_rounded,
                }, plan.mode.label),
                if (floors.length > 1)
                  _metricChip(Icons.layers_outlined, floors.join(' \u2192 ')),
              ],
            ),
            if (plan.flex != null && plan.feasible && plan.hasStart)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: WayFloTokens.successFill,
                    borderRadius: WayFloTokens.radiusControl,
                    border: Border.all(color: WayFloTokens.successBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 15,
                        color: WayFloTokens.successText,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'C\u00f2n ${plan.flex!.clamp(0, 720)} ph\u00fat th\u01b0 th\u1ea3 ngo\u00e0i th\u1eddi gian d\u1ef1 ph\u00f2ng.',
                          style: WayFloTypography.footnote.copyWith(
                            color: WayFloTokens.successText,
                            fontWeight: WayFloTypography.medium,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (_showInfo && hasInfo)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: _Notice(plan.warnings.first),
              ),
            for (final warning in general)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: _Notice(warning),
              ),
          ],
        ),
      ),
    );
  }

  /// Start / end markers that sit on the timeline rail itself.
  Widget _edgeNode({
    required String time,
    required IconData icon,
    required Color iconBg,
    required Color iconFg,
    required String title,
    String? subtitle,
    required bool start,
  }) {
    final timeColWidth = (46.0 * MediaQuery.textScalerOf(context).scale(1))
        .clamp(46.0, 74.0);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: timeColWidth,
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                time,
                style: WayFloTypography.caption.copyWith(
                  fontWeight: WayFloTypography.bold,
                  color: WayFloTokens.textPrimary,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: iconBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 14, color: iconFg),
                ),
                if (start)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: WayFloTokens.actionBlue.withValues(alpha: .28),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: start ? 10 : 0, top: 1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: WayFloTypography.headline),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: WayFloTypography.footnote.copyWith(
                        color: WayFloTokens.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// One-line row for a finished / skipped stop; tap to expand.
  Widget _collapsedStop(VisitStop stop, String state) {
    final skipped = state == 'SKIPPED';
    return Material(
      color: skipped
          ? WayFloTokens.bgTint.withValues(alpha: .72)
          : WayFloTokens.bgPrimary,
      shape: RoundedRectangleBorder(
        borderRadius: WayFloTokens.radiusCard,
        side: BorderSide(
          color: skipped
              ? WayFloTokens.borderSubtle
              : WayFloTokens.successBorder,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => setState(() => _expanded.add(stop.id)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(
                skipped
                    ? Icons.redo_rounded
                    : Icons.check_circle_outline_rounded,
                size: 18,
                color: skipped
                    ? WayFloTokens.textSecondary
                    : WayFloTokens.successText,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  stop.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WayFloTypography.subheadline.copyWith(
                    color: WayFloTokens.textSecondary,
                    decoration: skipped ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                skipped ? '\u0110\u00e3 b\u1ecf qua' : '\u0110\u00e3 xong',
                style: WayFloTypography.caption.copyWith(
                  color: WayFloTokens.textSecondary,
                ),
              ),
              const Icon(
                Icons.expand_more_rounded,
                size: 20,
                color: WayFloTokens.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Countdown while visiting / lateness warning for the current stop.
  Widget? _timingBanner(VisitPlan plan, VisitStop stop, String state) {
    final now = DateTime.now();
    final arrive = DateTime.tryParse(stop.json['arriveAt'] as String? ?? '');
    final leave = DateTime.tryParse(stop.json['leaveAt'] as String? ?? '');
    int? late;
    String? text;
    if (state == 'ARRIVED' && leave != null) {
      final left = leave.difference(now).inMinutes;
      if (left >= 0) {
        if (left > 720) return null;
        return _timingChip(
          Icons.timer_outlined,
          'C\u00f2n $left/${stop.minutes} ph\u00fat \u1edf \u0111\u00e2y',
          warn: false,
        );
      }
      late = -left;
      text = 'Qu\u00e1 gi\u1edd d\u1ef1 ki\u1ebfn $late ph\u00fat';
    } else if (state == 'PENDING' && arrive != null) {
      late = now.difference(arrive).inMinutes;
      text = 'Tr\u1ec5 $late ph\u00fat so v\u1edbi d\u1ef1 ki\u1ebfn';
    }
    if (late == null || late < 5 || late > 720 || text == null) return null;
    final minutesLate = late;
    final hasLater = plan.stops.any(
      (s) => !plan.protected(s) && s.id != stop.id,
    );
    return _timingChip(
      Icons.warning_amber_rounded,
      text,
      warn: true,
      action: hasLater && !_busy && !_stale
          ? () => _ask(
              initial:
                  'M\u00ecnh \u0111ang tr\u1ec5 $minutesLate ph\u00fat, h\u00e3y r\u00fat ng\u1eafn c\u00e1c \u0111i\u1ec3m c\u00f2n l\u1ea1i cho k\u1ecbp.',
            )
          : null,
    );
  }

  Widget _timingChip(
    IconData icon,
    String text, {
    required bool warn,
    VoidCallback? action,
  }) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: warn ? WayFloTokens.warningFill : WayFloTokens.successFill,
      borderRadius: WayFloTokens.radiusControl,
      border: Border.all(
        color: warn ? WayFloTokens.warningBorder : WayFloTokens.successBorder,
      ),
    ),
    child: Wrap(
      spacing: 8,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: warn ? WayFloTokens.warningText : WayFloTokens.successText,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                text,
                style: WayFloTypography.footnote.copyWith(
                  color: warn
                      ? WayFloTokens.warningText
                      : WayFloTokens.successText,
                  fontWeight: WayFloTypography.semibold,
                ),
              ),
            ),
          ],
        ),
        if (action != null)
          InkWell(
            onTap: action,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                'R\u00fat ng\u1eafn c\u00e1c \u0111i\u1ec3m sau',
                style: WayFloTypography.footnote.copyWith(
                  color: WayFloTokens.brandBlue,
                  fontWeight: WayFloTypography.bold,
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _walkConnector(int walkMinutes) {
    final timeColWidth = (46.0 * MediaQuery.textScalerOf(context).scale(1))
        .clamp(46.0, 74.0);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(width: timeColWidth),
          SizedBox(
            width: 28,
            child: Center(
              child: Container(
                width: 2,
                color: WayFloTokens.actionBlue.withValues(alpha: .28),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: WayFloTokens.bgPrimary.withValues(alpha: .9),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: WayFloTokens.borderSubtle),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.directions_walk_rounded,
                        size: 14,
                        color: WayFloTokens.brandBlue,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          '$walkMinutes phút đi bộ tới đây',
                          style: WayFloTypography.caption.copyWith(
                            color: WayFloTokens.textSecondary,
                            fontWeight: WayFloTypography.medium,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _timelineStop(
    VisitPlan plan,
    VisitStop stop,
    int index,
    bool editable, {
    required bool isLast,
  }) {
    final state = plan.stopStatus(stop.id);
    final isCurrent = plan.active && plan.next?.id == stop.id;
    final isDone = state == 'DONE';
    final isSkipped = state == 'SKIPPED';
    final badgeBg = isDone
        ? WayFloTokens.success
        : isSkipped
        ? WayFloTokens.disabled
        : isCurrent
        ? WayFloTokens.actionBlue
        : WayFloTokens.selectedFill;
    final badgeFg = isDone || isCurrent
        ? WayFloTokens.textInverse
        : isSkipped
        ? WayFloTokens.textSecondary
        : WayFloTokens.brandBlue;
    final timeColWidth = (46.0 * MediaQuery.textScalerOf(context).scale(1))
        .clamp(46.0, 74.0);
    final collapsed = (isDone || isSkipped) && !_expanded.contains(stop.id);
    return KeyedSubtree(
      key: isCurrent ? _currentKey : null,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: timeColWidth,
              child: Padding(
                padding: EdgeInsets.only(top: collapsed ? 10 : 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stop.arrive,
                      style: WayFloTypography.caption.copyWith(
                        fontWeight: WayFloTypography.bold,
                        color: isSkipped
                            ? WayFloTokens.textSecondary
                            : WayFloTokens.textPrimary,
                      ),
                    ),
                    if (stop.leave != '—' && !collapsed)
                      Text(
                        stop.leave,
                        style: WayFloTypography.caption.copyWith(
                          fontSize: 11,
                          color: WayFloTokens.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: 28,
              child: Column(
                children: [
                  SizedBox(height: collapsed ? 8 : 12),
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: badgeBg,
                      shape: BoxShape.circle,
                      border: isCurrent
                          ? Border.all(
                              color: WayFloTokens.lightAccent,
                              width: 2,
                            )
                          : null,
                    ),
                    child: isDone
                        ? Icon(Icons.check_rounded, size: 14, color: badgeFg)
                        : isSkipped
                        ? Icon(Icons.remove_rounded, size: 14, color: badgeFg)
                        : Text(
                            '${index + 1}',
                            style: WayFloTypography.caption.copyWith(
                              color: badgeFg,
                              fontWeight: WayFloTypography.bold,
                            ),
                          ),
                  ),
                  if (!isLast)
                    Expanded(
                      child: Container(
                        width: 2,
                        color: isDone
                            ? WayFloTokens.success.withValues(alpha: .35)
                            : WayFloTokens.actionBlue.withValues(alpha: .28),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 4 : 10),
                child: collapsed
                    ? _collapsedStop(stop, state)
                    : _stopCard(
                        plan,
                        stop,
                        editable,
                        isCurrent: isCurrent,
                        index: index,
                        onCollapse: (isDone || isSkipped)
                            ? () => setState(() => _expanded.remove(stop.id))
                            : null,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stopCard(
    VisitPlan plan,
    VisitStop stop,
    bool editable, {
    required bool isCurrent,
    required int index,
    VoidCallback? onCollapse,
  }) {
    final state = plan.stopStatus(stop.id);
    final isArrived = state == 'ARRIVED';
    final isDone = state == 'DONE';
    final isSkipped = state == 'SKIPPED';
    final timing = isCurrent ? _timingBanner(plan, stop, state) : null;
    final card = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: isCurrent
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  WayFloTokens.bgPrimary,
                  WayFloTokens.selectedFill.withValues(alpha: .55),
                ],
              )
            : null,
        color: isCurrent
            ? null
            : isSkipped
            ? WayFloTokens.bgTint.withValues(alpha: .72)
            : WayFloTokens.bgPrimary,
        borderRadius: WayFloTokens.radiusCard,
        border: Border.all(
          color: isCurrent
              ? WayFloTokens.brandBlue
              : isDone
              ? WayFloTokens.successBorder
              : WayFloTokens.borderSubtle,
          width: isCurrent ? 1.5 : 1,
        ),
        boxShadow: isSkipped
            ? null
            : isCurrent
            ? WayFloTokens.shadowControl
            : WayFloTokens.shadowSoft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isCurrent) ...[
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isArrived
                        ? WayFloTokens.successFill
                        : WayFloTokens.brandBlue,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isArrived
                            ? Icons.place_rounded
                            : Icons.navigation_rounded,
                        size: 13,
                        color: isArrived
                            ? WayFloTokens.successText
                            : WayFloTokens.textInverse,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'BÂY GIỜ',
                        style: WayFloTypography.caption.copyWith(
                          color: isArrived
                              ? WayFloTokens.successText
                              : WayFloTokens.textInverse,
                          fontWeight: WayFloTypography.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  'Chặng ${index + 1}/${plan.stops.length}',
                  style: WayFloTypography.footnote.copyWith(
                    color: WayFloTokens.brandBlue,
                    fontWeight: WayFloTypography.semibold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _placeImage(stop),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            stop.title,
                            style: WayFloTypography.headline.copyWith(
                              color: isSkipped
                                  ? WayFloTokens.textSecondary
                                  : WayFloTokens.textPrimary,
                              decoration: isSkipped
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ),
                        if (stop.suggested)
                          const Padding(
                            padding: EdgeInsets.only(left: 6),
                            child: Icon(
                              Icons.auto_awesome_outlined,
                              size: 14,
                              color: WayFloTokens.textSecondary,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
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
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _more(stop, current: isCurrent),
                  icon: const Icon(
                    Icons.more_horiz_rounded,
                    color: WayFloTokens.textSecondary,
                  ),
                )
              else if (onCollapse != null)
                IconButton(
                  tooltip: 'Thu gọn ${stop.title}',
                  visualDensity: VisualDensity.compact,
                  onPressed: onCollapse,
                  icon: const Icon(
                    Icons.expand_less_rounded,
                    color: WayFloTokens.textSecondary,
                  ),
                ),
            ],
          ),
          if (stop.pinned || state != 'PENDING' || stop.paired) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (state != 'PENDING')
                  _statusPill(
                    switch (state) {
                      'ARRIVED' => Icons.place_rounded,
                      'DONE' => Icons.check_circle_outline_rounded,
                      _ => Icons.redo_rounded,
                    },
                    switch (state) {
                      'ARRIVED' => 'Đang ghé',
                      'DONE' => 'Đã xong',
                      _ => 'Đã bỏ qua',
                    },
                    bg: switch (state) {
                      'ARRIVED' || 'DONE' => WayFloTokens.successFill,
                      _ => WayFloTokens.bgTint,
                    },
                    fg: switch (state) {
                      'ARRIVED' || 'DONE' => WayFloTokens.successText,
                      _ => WayFloTokens.textSecondary,
                    },
                  ),
                if (stop.pinned)
                  _statusPill(
                    Icons.push_pin_rounded,
                    'Giữ địa điểm',
                    bg: WayFloTokens.selectedFill,
                    fg: WayFloTokens.brandBlue,
                  ),
                if (stop.paired)
                  _statusPill(
                    Icons.people_outline_rounded,
                    'Hoạt động cùng lúc',
                    bg: WayFloTokens.bgTint,
                    fg: WayFloTokens.textSecondary,
                  ),
              ],
            ),
          ],
          for (final warning in _stopWarnings(plan, stop))
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: WayFloTokens.warningFill,
                  borderRadius: WayFloTokens.radiusControl,
                  border: Border.all(color: WayFloTokens.warningBorder),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 15,
                      color: WayFloTokens.warningText,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        warning,
                        style: WayFloTypography.footnote.copyWith(
                          color: WayFloTokens.warningText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (isCurrent) ...[
            if (timing != null) ...[const SizedBox(height: 10), timing],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: _busy || _stale
                      ? null
                      : isArrived
                      ? () => _progress('DONE', stop: stop)
                      : () => _openMap(stop: stop, directions: true),
                  icon: Icon(
                    isArrived
                        ? Icons.check_circle_outline_rounded
                        : Icons.directions_rounded,
                    size: 18,
                  ),
                  label: Text(isArrived ? 'Xong, đi tiếp' : 'Chỉ đường'),
                ),
                OutlinedButton.icon(
                  onPressed: _busy || _stale
                      ? null
                      : isArrived
                      ? () => _openMap(stop: stop, directions: true)
                      : () => _progress('ARRIVE', stop: stop),
                  icon: Icon(
                    isArrived
                        ? Icons.directions_outlined
                        : Icons.where_to_vote_outlined,
                    size: 18,
                  ),
                  label: Text(isArrived ? 'Chỉ đường' : 'Đã đến'),
                ),
              ],
            ),
          ],
          if (editable && (!plan.active || isCurrent)) ...[
            if (isCurrent) ...[
              const SizedBox(height: 10),
              const Divider(height: 1, color: WayFloTokens.borderSubtle),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _stopActionChip(
                  icon: Icons.swap_horiz_rounded,
                  label: 'Đổi nơi',
                  onTap: stop.pinned ? null : () => _replace(stop),
                ),
                _stopActionChip(
                  icon: Icons.schedule_rounded,
                  label: 'Thời lượng',
                  onTap: () => _duration(stop),
                ),
              ],
            ),
          ],
          if (!stop.routeKnown && (index > 0 || plan.hasStart)) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 14,
                  color: WayFloTokens.warningText,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Chặng tới đây chưa được xác minh',
                    style: WayFloTypography.caption.copyWith(
                      color: WayFloTokens.warningText,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
    if (!isCurrent || !plan.active || _busy || _stale) return card;
    // Swipe shortcuts for the current stop; both ask for confirmation first.
    Widget swipeBg(bool right) => Container(
      alignment: right ? Alignment.centerLeft : Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: right ? WayFloTokens.successFill : WayFloTokens.bgTint,
        borderRadius: WayFloTokens.radiusCard,
      ),
      child: Icon(
        right ? Icons.check_circle_outline_rounded : Icons.redo_rounded,
        color: right ? WayFloTokens.successText : WayFloTokens.textSecondary,
      ),
    );
    return Dismissible(
      key: ValueKey('swipe-${stop.id}-$state'),
      background: swipeBg(true),
      secondaryBackground: swipeBg(false),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.endToStart) {
          if (await _confirmSwipe(
            'B\u1ecf qua ${stop.title}?',
            'B\u1ecf qua',
          )) {
            await _progress('SKIP', stop: stop);
          }
        } else if (isArrived) {
          if (await _confirmSwipe(
            'Xong ${stop.title}, \u0111i ti\u1ebfp?',
            'Xong',
          )) {
            await _progress('DONE', stop: stop);
          }
        } else if (await _confirmSwipe(
          'X\u00e1c nh\u1eadn b\u1ea1n \u0111\u00e3 \u0111\u1ebfn ${stop.title}?',
          '\u0110\u00e3 \u0111\u1ebfn',
        )) {
          await _progress('ARRIVE', stop: stop);
        }
        return false;
      },
      child: card,
    );
  }

  Widget _footer(VisitPlan plan, bool editable) => DecoratedBox(
    decoration: const BoxDecoration(
      color: WayFloTokens.bgPrimary,
      border: Border(top: BorderSide(color: WayFloTokens.borderSubtle)),
      boxShadow: WayFloTokens.shadowControl,
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: LayoutBuilder(
        builder: (context, box) {
          final compactScale =
              box.maxWidth >= 280 &&
              MediaQuery.textScalerOf(context).scale(1) <= 1.35;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!plan.finished && !plan.active) ...[
                FilledButton.icon(
                  onPressed: editable && plan.feasible
                      ? () => _progress(
                          plan.status == 'PAUSED' ? 'RESUME' : 'START',
                        )
                      : null,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(
                    plan.status == 'PAUSED'
                        ? 'Tiếp tục buổi đi'
                        : 'Bắt đầu buổi đi',
                  ),
                ),
                const SizedBox(height: 6),
              ],
              if (!plan.finished)
                if (compactScale)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: editable ? _ask : null,
                          icon: const Icon(
                            Icons.auto_awesome_outlined,
                            size: 18,
                          ),
                          label: const Text('Hỏi trợ lý'),
                        ),
                      ),
                      if (plan.canUndo) ...[
                        const SizedBox(width: 10),
                        OutlinedButton.icon(
                          onPressed: editable
                              ? () => _edit({'type': 'UNDO'})
                              : null,
                          icon: const Icon(Icons.undo_rounded, size: 18),
                          label: const Text('Hoàn tác'),
                        ),
                      ],
                    ],
                  )
                else
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      OutlinedButton.icon(
                        onPressed: editable ? _ask : null,
                        icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                        label: const Text('Hỏi trợ lý'),
                      ),
                      if (plan.canUndo)
                        OutlinedButton.icon(
                          onPressed: editable
                              ? () => _edit({'type': 'UNDO'})
                              : null,
                          icon: const Icon(Icons.undo_rounded, size: 18),
                          label: const Text('Hoàn tác'),
                        ),
                    ],
                  ),
            ],
          );
        },
      ),
    ),
  );
}

Widget _panel({
  required Widget child,
  EdgeInsetsGeometry padding = const EdgeInsets.all(14),
}) => DecoratedBox(
  decoration: const BoxDecoration(
    borderRadius: WayFloTokens.radiusCard,
    boxShadow: WayFloTokens.shadowSoft,
  ),
  child: Material(
    color: WayFloTokens.bgPrimary,
    shape: const RoundedRectangleBorder(
      borderRadius: WayFloTokens.radiusCard,
      side: BorderSide(color: WayFloTokens.borderSubtle),
    ),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: padding, child: child),
  ),
);

Widget _countPill(String text) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
  decoration: BoxDecoration(
    color: WayFloTokens.selectedFill,
    borderRadius: BorderRadius.circular(999),
  ),
  child: Text(
    text,
    style: WayFloTypography.caption.copyWith(
      color: WayFloTokens.brandBlue,
      fontWeight: WayFloTypography.semibold,
    ),
  ),
);

Widget _metricChip(IconData icon, String text) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
  decoration: BoxDecoration(
    color: WayFloTokens.bgTint,
    borderRadius: BorderRadius.circular(8),
  ),
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 14, color: WayFloTokens.brandBlue),
      const SizedBox(width: 4),
      Flexible(
        child: Text(
          text,
          style: WayFloTypography.footnote.copyWith(
            color: WayFloTokens.textPrimary,
            fontWeight: WayFloTypography.medium,
          ),
        ),
      ),
    ],
  ),
);

Widget _statusPill(
  IconData icon,
  String text, {
  required Color bg,
  required Color fg,
}) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
  decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 13, color: fg),
      const SizedBox(width: 4),
      Flexible(
        child: Text(
          text,
          style: WayFloTypography.caption.copyWith(
            color: fg,
            fontWeight: WayFloTypography.medium,
          ),
        ),
      ),
    ],
  ),
);

Widget _stopActionChip({
  required IconData icon,
  required String label,
  required VoidCallback? onTap,
}) => Material(
  color: onTap == null ? WayFloTokens.bgTint : WayFloTokens.selectedFill,
  borderRadius: WayFloTokens.radiusControl,
  child: InkWell(
    onTap: onTap,
    borderRadius: WayFloTokens.radiusControl,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 36),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: onTap == null
                  ? WayFloTokens.disabledLabel
                  : WayFloTokens.brandBlue,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                style: WayFloTypography.footnote.copyWith(
                  color: onTap == null
                      ? WayFloTokens.disabledLabel
                      : WayFloTokens.brandBlue,
                  fontWeight: WayFloTypography.semibold,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  ),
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

class _Notice extends StatelessWidget {
  const _Notice(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: WayFloTokens.bgTint,
      borderRadius: WayFloTokens.radiusControl,
      border: Border.all(color: WayFloTokens.borderSubtle),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: WayFloTokens.textSecondary,
          ),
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
    ),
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
  const _AskSheet({this.initial = ''});
  final String initial;
  @override
  State<_AskSheet> createState() => _AskSheetState();
}

class _AskSheetState extends State<_AskSheet> {
  late final text = TextEditingController(text: widget.initial);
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
