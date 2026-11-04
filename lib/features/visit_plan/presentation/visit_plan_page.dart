import 'dart:async';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_models.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_source.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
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
        final proposal = await _source.proposal(
          widget.planId,
          widget.proposalId!,
        );
        if (mounted) await _showPreview(proposal);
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
      if (mounted) await _showPreview(proposal);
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
    final apply = await showModalBottomSheet<bool>(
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
        builder: (context) => AlertDialog(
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
    final minutes = await showModalBottomSheet<int>(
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

  Future<void> _more(VisitStop stop) async {
    final choice = await showModalBottomSheet<String>(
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
                stop.pinned ? 'Bỏ ghim địa điểm' : 'Ghim địa điểm này',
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
    final text = await showModalBottomSheet<String>(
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
          builder: (context) => AlertDialog(
            title: const Text('Trợ lý Wayflo'),
            content: SingleChildScrollView(child: Text(answer.reply)),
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

  Future<void> _openMap({
    VisitStop? stop,
    bool directions = false,
    bool returning = false,
  }) async {
    if (_plan == null || _busy || _stale) return;
    final plan = _plan!;
    bool confirmedStart = false;
    if (directions || returning) {
      final fromLabel = returning
          ? plan.stops.lastWhere((s) => !s.paired).title
          : stop?.json['walkFromLabel'] as String?;
      if (fromLabel != null) {
        final choice = await showDialog<String>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Xác nhận điểm bắt đầu'),
            content: Text(
              'Bạn đang ở $fromLabel? Đây là điểm theo lịch trình, không phải vị trí được theo dõi tự động.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Hủy'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, 'OTHER'),
                child: const Text('Chọn điểm khác'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, 'YES'),
                child: const Text('Đúng, chỉ đường'),
              ),
            ],
          ),
        );
        if (!mounted || choice == null) return;
        confirmedStart = choice == 'YES';
      }
    }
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
      PreparedRoute? prepared;
      if (returning && plan.returnTo != null && confirmedStart) {
        final last = plan.stops.lastWhere((s) => !s.paired);
        prepared = PreparedRoute(
          destination: RouteDestination(
            name: plan.json['returnLabel'] as String? ?? 'Điểm quay về',
            to: plan.returnTo,
          ),
          start: StartPoint(
            endpoint: PoiEndpoint(last.poiId),
            title: last.title,
          ),
          mode: plan.mode,
        );
      } else if (directions &&
          confirmedStart &&
          stop != null &&
          stop.walkFrom != null &&
          stop.routeKnown &&
          !stop.paired) {
        prepared = PreparedRoute(
          destination: RouteDestination(poiId: stop.poiId, name: stop.title),
          start: StartPoint(
            endpoint: stop.walkFrom!,
            title: 'Điểm trước trong lịch trình',
          ),
          mode: plan.mode,
        );
      }
      // This opens the existing route setup/overview, never marks a stop arrived automatically.
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => Building3DPage(
            building: building,
            initialPoiId: stop?.poiId,
            preparedRoute: prepared,
            initialRouteDestination: prepared != null
                ? null
                : returning && plan.returnTo != null
                ? RouteDestination(name: 'Điểm quay về', to: plan.returnTo)
                : directions && stop != null
                ? RouteDestination(poiId: stop.poiId, name: stop.title)
                : null,
            openDirectionsToInitialPoi:
                directions && prepared == null && stop != null,
            defaultRouteMode: plan.mode,
            journeyTitle: 'Buổi đi của bạn',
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
    return Scaffold(
      backgroundColor: WayFloTokens.bgSecondary,
      appBar: AppBar(
        title: const Text('Buổi đi của bạn'),
        actions: [
          IconButton(
            tooltip: 'Tải lại kế hoạch',
            onPressed: _busy ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
          if (plan != null)
            PopupMenuButton<String>(
              enabled: !_busy,
              onSelected: (value) async {
                if (value == 'DELETE') {
                  final yes = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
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
                  const PopupMenuItem(value: 'PAUSE', child: Text('Tạm dừng')),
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
              MaterialBanner(
                content: Text(_error!),
                actions: [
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
                child: RefreshIndicator(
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
                          child: _stopCard(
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
                  Text(
                    plan.hasReturn
                        ? 'Về điểm xuất phát ~${plan.returnAt}'
                        : 'Rời điểm cuối ~${plan.end}',
                    style: WayFloTypography.title3,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ngân sách tới ${plan.returnBy} · Dự phòng ${plan.buffer} phút',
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
              'Theo lịch dự kiến: còn ${plan.flex!.clamp(0, 720)} phút ngoài dự phòng.',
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

  Widget _stopCard(VisitPlan plan, VisitStop stop, bool editable) {
    final index = plan.stops.indexWhere(
      (s) => s.id == stop.id,
    ); // stable IDs, not time order, drive edits
    final state = plan.stopStatus(stop.id);
    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 15,
                backgroundColor: WayFloTokens.bgTint,
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(color: WayFloTokens.actionBlue),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(stop.title, style: WayFloTypography.headline),
                    Text(
                      '${stop.floor} · ${stop.minutes} phút',
                      style: WayFloTypography.subheadline,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${stop.arrive}–${stop.leave}',
                      style: WayFloTypography.caption,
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
              _tag(
                stop.pinned
                    ? Icons.push_pin
                    : stop.suggested
                    ? Icons.auto_awesome_outlined
                    : Icons.person_outline,
                stop.pinned
                    ? 'Đã ghim'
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
          if (stop.purpose.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(stop.purpose, style: WayFloTypography.caption),
            ),
          if (editable)
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed: stop.pinned
                      ? null
                      : () => _edit({'type': 'REPLACE', 'stopId': stop.id}),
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
          if (stop.walkMinutes != null)
            Text(
              'Chặng tới đây ~${stop.walkMinutes} phút đi bộ',
              style: WayFloTypography.caption,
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

  Widget _footer(VisitPlan plan, bool editable) => Container(
    color: Colors.white,
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!plan.finished && !plan.active)
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: editable && plan.feasible
                  ? () =>
                        _progress(plan.status == 'PAUSED' ? 'RESUME' : 'START')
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
  );
}

Widget _panel({required Widget child}) => Container(
  padding: const EdgeInsets.all(16),
  decoration: BoxDecoration(
    color: WayFloTokens.bgPrimary,
    borderRadius: WayFloTokens.radiusCard,
    border: Border.all(color: WayFloTokens.borderSubtle),
  ),
  child: child,
);
Widget _tag(IconData icon, String text) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    Icon(icon, size: 16, color: WayFloTokens.actionBlue),
    const SizedBox(width: 4),
    Flexible(child: Text(text, style: WayFloTypography.caption)),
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
      Expanded(child: Text(text, style: WayFloTypography.caption)),
    ],
  );
}

class VisitProposalSheet extends StatelessWidget {
  const VisitProposalSheet({super.key, required this.proposal});
  final VisitProposal proposal;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Thử trước khi đổi',
                  style: WayFloTypography.title2,
                ),
              ),
              IconButton(
                tooltip: 'Đóng xem trước',
                onPressed: () => Navigator.pop(context, false),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const Text(
            'Xem tác động trước khi áp dụng. Kế hoạch hiện tại chưa đổi.',
            style: WayFloTypography.subheadline,
          ),
          const SizedBox(height: 20),
          for (final change in proposal.changes)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _change(change),
            ),
          if (proposal.changes.isEmpty)
            const Text('Không có thay đổi ở các điểm dừng.'),
          const Divider(height: 28),
          Text(
            proposal.candidate.hasReturn
                ? 'Về điểm xuất phát ~${proposal.candidate.returnAt}'
                : 'Rời điểm cuối ~${proposal.candidate.end}',
            style: WayFloTypography.headline,
          ),
          Text(
            '${proposal.candidate.walking} phút đi bộ · Dự phòng ${proposal.candidate.buffer} phút',
            style: WayFloTypography.subheadline,
          ),
          for (final warning in proposal.candidate.warnings)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: _Notice(warning),
            ),
          const SizedBox(height: 20),
          if (!proposal.canApply)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Chưa thể áp dụng vì còn xung đột. Giữ kế hoạch cũ rồi thử giảm thời lượng hoặc bớt một điểm.',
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
            child: const Text('Giữ kế hoạch cũ'),
          ),
        ],
      ),
    ),
  );

  Widget _change(Map<String, dynamic> change) {
    String value(Object? raw) => raw is String ? visitClock(raw) : '$raw';
    final description = switch (change['kind']) {
      'DURATION' => '${change['before']} → ${change['after']} phút',
      'PIN' =>
        change['after'] == true
            ? 'Ghim địa điểm, không tự đổi hoặc bỏ'
            : 'Bỏ ghim địa điểm',
      'TIME' =>
        'Giờ ghé ${value(change['before'])} → ${value(change['after'])}',
      'REMOVED' => 'Bỏ khỏi lịch trình',
      'REPLACED' => 'Đổi sang ${change['after']}',
      'ADDED' => 'Thêm vào lịch trình',
      'RETURN' => 'Thay đổi cách tính chặng quay về',
      _ => 'Điều chỉnh lịch trình',
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          change['kind'] == 'REMOVED'
              ? Icons.remove_circle_outline
              : Icons.change_circle_outlined,
          color: WayFloTokens.actionBlue,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                change['title'] as String? ?? '',
                style: WayFloTypography.headline,
              ),
              const SizedBox(height: 3),
              Text(description, style: WayFloTypography.subheadline),
            ],
          ),
        ),
      ],
    );
  }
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
        TextField(
          controller: text,
          autofocus: true,
          minLines: 2,
          maxLines: 4,
          maxLength: 1000,
          decoration: const InputDecoration(
            hintText: 'Ví dụ: giữ quán cà phê, đổi điểm mua sắm thành nhà sách',
          ),
          onChanged: (_) => setState(() {}),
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
