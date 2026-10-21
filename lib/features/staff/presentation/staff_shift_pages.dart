import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/flow_ui.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';
import 'package:wayflo_mobile/features/staff/data/staff_source.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_widgets.dart';
import 'reference_staff_widgets.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_widgets.dart';

class StaffShiftDetailPage extends StatefulWidget {
  const StaffShiftDetailPage({
    super.key,
    required this.shift,
    required this.buildingName,
    required this.source,
    required this.accountId,
  });
  final StaffShift shift;
  final String buildingName, accountId;
  final StaffSource source;
  @override
  State<StaffShiftDetailPage> createState() => _StaffShiftDetailPageState();
}

class _StaffShiftDetailPageState extends State<StaffShiftDetailPage> {
  late StaffShift _shift = widget.shift;
  bool _busy = false;
  bool _mutationDone = false;
  bool _loadingDetails = true, _detailFailed = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _loadLatest();
  }

  Future<void> _loadLatest() async {
    setState(() {
      _loadingDetails = true;
      _error = null;
    });
    try {
      await _refresh();
      if (mounted) setState(() => _detailFailed = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          _detailFailed = true;
          _error = staffError(e);
        });
      }
    } finally {
      if (mounted) setState(() => _loadingDetails = false);
    }
  }

  Future<void> _refresh() async {
    final current = await widget.source.detail(
      _shift.id,
      buildingId: _shift.buildingId,
      staffId: widget.accountId,
    );
    if (current.id != _shift.id ||
        current.staffId != widget.accountId ||
        current.buildingId != _shift.buildingId) {
      throw const StaffApiException(
        'Ca không còn trong danh sách được phân công.',
      );
    }
    if (mounted) {
      setState(() {
        _shift = current;
        _mutationDone = false;
        _detailFailed = false;
      });
    }
  }

  Future<void> _action(bool start) async {
    if (_busy || _mutationDone || _loadingDetails || _detailFailed) return;
    final confirmed = await staffConfirm(
      context,
      start ? 'Bắt đầu ca?' : 'Kết thúc ca?',
      start
          ? 'Xác nhận bắt đầu ${_shift.title.toLowerCase()} tại ${widget.buildingName}.'
          : 'Ca sẽ chuyển sang đã hoàn thành. Hãy kiểm tra công việc còn lại và bàn giao trước khi kết thúc.',
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    var changed = false;
    try {
      if (start) {
        await widget.source.start(_shift.id);
      } else {
        await widget.source.complete(_shift.id);
      }
      changed = true;
      if (mounted) setState(() => _mutationDone = true);
      await _refresh();
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = changed
              ? 'Thao tác đã gửi thành công nhưng chưa tải được trạng thái mới. Quay lại và làm mới danh sách, không gửi lại.'
              : staffError(e),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handover(bool incoming) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => StaffHandoverPage(
          shift: _shift,
          incoming: incoming,
          source: widget.source,
          buildingName: widget.buildingName,
        ),
      ),
    );
    if (mounted) {
      try {
        await _refresh();
      } catch (e) {
        if (mounted) {
          setState(() {
            _error = staffError(e);
            _detailFailed = true;
          });
        }
      }
    }
  }

  Future<void> _create() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => StaffCreateHandoverPage(
          shift: _shift,
          source: widget.source,
          buildingName: widget.buildingName,
        ),
      ),
    );
    if (mounted) {
      try {
        await _refresh();
      } catch (e) {
        if (mounted) {
          setState(() {
            _error = staffError(e);
            _detailFailed = true;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) => StaffScaffold(
    title: 'Chi tiết ca',
    background: 'soft-waves-portrait.png',
    bottom: _shift.canStart || _shift.canComplete
        ? FlowActionBar(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_busy) const LinearProgressIndicator(minHeight: 2),
                if (_shift.canStart)
                  AppPrimaryButton(
                    text: 'Bắt đầu ca',
                    icon: Icons.play_arrow_rounded,
                    onPressed:
                        _busy ||
                            _mutationDone ||
                            _loadingDetails ||
                            _detailFailed
                        ? null
                        : () => _action(true),
                  ),
                if (_shift.canComplete) ...[
                  AppPrimaryButton(
                    text: 'Tạo bàn giao cho ca sau',
                    icon: Icons.assignment_outlined,
                    onPressed:
                        _busy ||
                            _mutationDone ||
                            _loadingDetails ||
                            _detailFailed
                        ? null
                        : _create,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed:
                        _busy ||
                            _mutationDone ||
                            _loadingDetails ||
                            _detailFailed
                        ? null
                        : () => _action(false),
                    child: const Text('Kết thúc ca'),
                  ),
                ],
              ],
            ),
          )
        : null,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_loadingDetails)
            const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: LinearProgressIndicator(minHeight: 2),
            ),
          if (_detailFailed) ...[
            const StaffNotice(
              'Chưa xác nhận được thông tin ca mới nhất. Các thao tác tạm khóa để tránh cập nhật nhầm.',
            ),
            TextButton(
              onPressed: _loadingDetails ? null : _loadLatest,
              child: const Text('Tải lại chi tiết ca'),
            ),
          ],
          _ShiftDetailSummary(_shift),
          if (_shift.wasAutoCompleted) ...[
            const SizedBox(height: 12),
            _ShiftClosureNotice(_shift),
          ],
          const StaffSection('Ghi chú ca trực'),
          StaffOverviewSurface(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _DetailIcon(Icons.description_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _shift.displayNotes.isEmpty
                          ? 'Chưa có ghi chú từ quản lý.'
                          : _shift.displayNotes,
                      style: const WfDashTextStyle.body(
                        color: WfDashColors.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const StaffSection('Bàn giao'),
          _ShiftHandoverLink(
            title: 'Nhận từ ca trước',
            subtitle: 'Xem nội dung và phản hồi',
            icon: Icons.move_to_inbox_outlined,
            onTap: () {
              if (!_loadingDetails && !_detailFailed && !_busy) _handover(true);
            },
          ),
          const SizedBox(height: 12),
          _ShiftHandoverLink(
            title: 'Gửi cho ca sau',
            subtitle: 'Theo dõi trạng thái phản hồi',
            icon: Icons.outbox_outlined,
            onTap: () {
              if (!_loadingDetails && !_detailFailed && !_busy) {
                _handover(false);
              }
            },
          ),
          if (_error != null) ...[
            StaffNotice(_error!, error: true),
            const SizedBox(height: 12),
          ],
        ],
      ),
    ),
  );
}

class _DetailIcon extends StatelessWidget {
  const _DetailIcon(this.icon);
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      color: const Color(0xFFEAF4FF),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(icon, color: WfDashColors.primary, size: 26),
  );
}

class _ShiftDetailSummary extends StatelessWidget {
  const _ShiftDetailSummary(this.shift);
  final StaffShift shift;
  @override
  Widget build(BuildContext context) {
    final color = shift.wasAutoCompleted
        ? WfDashSemantic.warningText
        : switch (shift.status) {
            'SCHEDULED' => WfDashColors.primary,
            'IN_PROGRESS' || 'COMPLETED' => WfDashColors.success,
            'NO_SHOW' => WfDashColors.danger,
            _ => WfDashColors.textSecondary,
          };
    final badge = StaffBadge(shift.statusLabel, color: color);
    final large = MediaQuery.textScalerOf(context).scale(14) > 18;
    return StaffOverviewSurface(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                StaffShiftIcon(shift.type),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    shift.title,
                    style: const WfDashTextStyle.cardTitle(),
                  ),
                ),
                if (!large) ...[const SizedBox(width: 8), badge],
              ],
            ),
            if (large) ...[
              const SizedBox(height: 12),
              Align(alignment: Alignment.centerLeft, child: badge),
            ],
            const SizedBox(height: 12),
            Text(
              '${const ['Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy', 'Chủ Nhật'][shift.start.weekday - 1]}, ${staffDate(shift.start)}',
              style: const WfDashTextStyle.body(
                color: WfDashColors.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: _time('Bắt đầu', shift.start)),
                const Expanded(
                  child: Row(
                    children: [
                      Expanded(child: Divider()),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Icon(
                          Icons.schedule_outlined,
                          color: WfDashColors.primary,
                          size: 24,
                        ),
                      ),
                      Expanded(child: Divider()),
                    ],
                  ),
                ),
                Expanded(child: _time('Kết thúc', shift.end, end: true)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _time(String label, DateTime date, {bool end = false}) => Column(
    crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const WfDashTextStyle.caption(color: WfDashColors.textSecondary),
      ),
      const SizedBox(height: 4),
      Text(staffTime(date), style: const WfDashTextStyle.pageTitle()),
      if (end && staffDate(shift.start) != staffDate(date))
        Text(
          staffDate(date),
          style: const WfDashTextStyle.caption(
            color: WfDashColors.textSecondary,
          ),
        ),
    ],
  );
}

class _ShiftClosureNotice extends StatelessWidget {
  const _ShiftClosureNotice(this.shift);
  final StaffShift shift;
  @override
  Widget build(BuildContext context) {
    // Keep the server's actual closure explanation; never invent a timestamp.
    final match = RegExp(
      r'\[Tự kết thúc lúc ([^\]]*)\]',
    ).firstMatch(shift.notes);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7E7),
        border: Border.all(color: const Color(0xFFFFD98A)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.schedule_outlined,
            color: WfDashSemantic.warningText,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Hệ thống đã đóng ca',
                  style: WfDashTextStyle.cardTitle(
                    color: WfDashSemantic.warningText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  match?.group(1) ?? 'Ca đã được hệ thống tự động kết thúc.',
                  style: const WfDashTextStyle.body(
                    color: WfDashSemantic.warningText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ShiftHandoverLink extends StatelessWidget {
  const _ShiftHandoverLink({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });
  final String title, subtitle;
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => StaffOverviewSurface(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _DetailIcon(icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const WfDashTextStyle.cardTitle()),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const WfDashTextStyle.body(
                    color: WfDashColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.chevron_right, color: WfDashColors.textSecondary),
        ],
      ),
    ),
  );
}

class StaffHandoverPage extends StatefulWidget {
  const StaffHandoverPage({
    super.key,
    required this.shift,
    required this.incoming,
    required this.source,
    required this.buildingName,
  });
  final StaffShift shift;
  final bool incoming;
  final StaffSource source;
  final String buildingName;
  @override
  State<StaffHandoverPage> createState() => _StaffHandoverPageState();
}

class _StaffHandoverPageState extends State<StaffHandoverPage> {
  StaffHandover? _handover;
  bool _loading = true, _busy = false;
  String? _error;
  final _reason = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _disputing = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final h = await widget.source.handover(
        widget.shift.id,
        incoming: widget.incoming,
      );
      if (mounted) setState(() => _handover = h);
    } catch (e) {
      if (mounted) setState(() => _error = staffError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _respond(bool accept) async {
    if (_busy || _handover?.status != 'PENDING') return;
    if (!accept && !(_form.currentState?.validate() ?? false)) return;
    final ok = await staffConfirm(
      context,
      accept ? 'Chấp nhận bàn giao?' : 'Không đồng ý bàn giao?',
      'Phản hồi sẽ được gửi đến quản lý. Theo cơ chế hiện tại, cả hai lựa chọn đều bắt đầu ca tiếp nhận của bạn.',
    );
    if (!ok || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.source.respond(
        _handover!.id,
        accept: accept,
        reason: _reason.text.trim(),
      );
      final old = _handover!;
      _handover = StaffHandover(
        id: old.id,
        outgoingId: old.outgoingId,
        incomingId: old.incomingId,
        time: old.time,
        status: accept ? 'ACCEPTED' : 'REJECTED',
        notes: old.notes,
        reason: accept ? '' : _reason.text.trim(),
      );
      if (mounted) {
        setState(() => _disputing = false);
        await _load();
      }
    } catch (e) {
      if (mounted) setState(() => _error = staffError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => StaffScaffold(
    title: widget.incoming ? 'Bàn giao nhận' : 'Bàn giao gửi',
    background: widget.incoming
        ? 'ice-glass-landscape.png'
        : 'atrium-corner-portrait.png',
    child: _loading
        ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
        : SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null) ...[
                  StaffNotice(_error!, error: true),
                  TextButton(
                    onPressed: _busy ? null : _load,
                    child: const Text('Thử lại'),
                  ),
                ],
                if (_handover == null && _error == null)
                  const VisitorStateCard(
                    icon: Icons.assignment_outlined,
                    title: 'Chưa có biên bản',
                    message: 'Ca này chưa có bàn giao ở chiều bạn đang xem.',
                  ),
                if (_handover case final h?) ...[
                  StaffCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        StaffBadge(
                          h.statusLabel,
                          color: h.status == 'PENDING'
                              ? WfDashSemantic.warningText
                              : h.status == 'REJECTED'
                              ? WfDashColors.danger
                              : WfDashColors.textSecondary,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          widget.buildingName,
                          style: const WfDashTextStyle.cardTitle(),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${widget.shift.title} · ${shiftSchedule(widget.shift)}',
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Bàn giao lúc ${staffTime(h.time)} · ${staffDate(h.time)}',
                          style: const WfDashTextStyle.caption(
                            color: WfDashColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const StaffSection('Nội dung / công việc còn lại'),
                  StaffCard(
                    child: Text(
                      h.notes.isEmpty ? 'Không có ghi chú.' : h.notes,
                      style: const WfDashTextStyle.body(),
                    ),
                  ),
                  if (h.reason.isNotEmpty) ...[
                    const StaffSection('Lý do không đồng ý'),
                    StaffNotice(h.reason, error: true),
                  ],
                  if (widget.incoming && h.status == 'PENDING') ...[
                    const SizedBox(height: 20),
                    const StaffNotice(
                      'Phản hồi bàn giao sẽ bắt đầu ca tiếp nhận của bạn.',
                    ),
                    const SizedBox(height: 16),
                    if (_busy)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: LinearProgressIndicator(minHeight: 2),
                      ),
                    AppPrimaryButton(
                      text: 'Chấp nhận bàn giao',
                      icon: Icons.check_rounded,
                      onPressed: _busy ? null : () => _respond(true),
                    ),
                    const SizedBox(height: 12),
                    if (!_disputing)
                      OutlinedButton(
                        onPressed: _busy
                            ? null
                            : () => setState(() => _disputing = true),
                        child: const Text('Không đồng ý'),
                      ),
                    if (_disputing)
                      Form(
                        key: _form,
                        child: Column(
                          children: [
                            TextFormField(
                              controller: _reason,
                              maxLength: 1000,
                              minLines: 3,
                              maxLines: 6,
                              enabled: !_busy,
                              decoration: staffInput('Lý do không đồng ý'),
                              validator: (v) => (v ?? '').trim().isEmpty
                                  ? 'Vui lòng nhập lý do.'
                                  : null,
                            ),
                            AppPrimaryButton(
                              text: 'Gửi phản hồi',
                              icon: Icons.send_outlined,
                              onPressed: _busy ? null : () => _respond(false),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              ],
            ),
          ),
  );
}

InputDecoration staffInput(String label) => InputDecoration(
  labelText: label,
  filled: true,
  fillColor: Colors.white,
  alignLabelWithHint: true,
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: WfDashColors.cardBorder),
  ),
);

class StaffCreateHandoverPage extends StatefulWidget {
  const StaffCreateHandoverPage({
    super.key,
    required this.shift,
    required this.source,
    required this.buildingName,
  });
  final StaffShift shift;
  final StaffSource source;
  final String buildingName;
  @override
  State<StaffCreateHandoverPage> createState() =>
      _StaffCreateHandoverPageState();
}

class _StaffCreateHandoverPageState extends State<StaffCreateHandoverPage> {
  final _notes = TextEditingController();
  final _form = GlobalKey<FormState>();
  List<StaffShift> _recipients = [];
  String? _selected, _error;
  bool _loading = true, _busy = false, _sent = false, _allowLeave = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final outgoing = await widget.source.handover(
        widget.shift.id,
        incoming: false,
      );
      if (outgoing != null) {
        throw const StaffApiException(
          'Ca này đã có biên bản bàn giao. Hãy quay lại để xem biên bản đã gửi.',
        );
      }
      final shifts = await widget.source.shifts(widget.shift.buildingId);
      if (mounted) {
        setState(
          () => _recipients = shifts
              .where(
                (s) =>
                    s.id != widget.shift.id &&
                    s.canStart &&
                    s.start.isAfter(widget.shift.start),
              )
              .toList(),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = staffError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _leave() async {
    if (_busy) return;
    if (!_sent &&
        (_notes.text.isNotEmpty || _selected != null) &&
        !await staffConfirm(
          context,
          'Bỏ bản nháp?',
          'Nội dung bàn giao chưa gửi sẽ không được lưu.',
        )) {
      return;
    }
    if (!mounted) return;
    setState(() => _allowLeave = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context);
    });
  }

  Future<void> _send() async {
    if (_busy || _sent || !(_form.currentState?.validate() ?? false)) return;
    final ok = await staffConfirm(
      context,
      'Gửi biên bản bàn giao?',
      'Gửi thành công sẽ kết thúc ca hiện tại. Nội dung sẽ chuyển cho ca tiếp nhận đã chọn.',
    );
    if (!ok || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final existing = await widget.source.handover(
        widget.shift.id,
        incoming: false,
      );
      if (existing != null) {
        if (mounted) setState(() => _sent = true);
        return;
      }
      await widget.source.createHandover(
        widget.shift.id,
        _selected!,
        _notes.text.trim(),
      );
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (mounted) {
        setState(() => _error = '${staffError(e)} Nội dung vẫn được giữ.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop:
        _allowLeave ||
        _sent ||
        (!_busy && _notes.text.isEmpty && _selected == null),
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _leave();
    },
    child: StaffScaffold(
      title: 'Tạo bàn giao',
      bottom: _sent
          ? null
          : FlowActionBar(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_busy) const LinearProgressIndicator(minHeight: 2),
                  AppPrimaryButton(
                    text: _busy ? 'Đang gửi…' : 'Xác nhận gửi',
                    icon: Icons.send_outlined,
                    onPressed: _busy || _loading || _recipients.isEmpty
                        ? null
                        : _send,
                  ),
                ],
              ),
            ),
      background: 'glass-loop-landscape.png',
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: _sent
            ? VisitorStateCard(
                icon: Icons.check_circle_outline,
                title: 'Đã gửi bàn giao',
                message:
                    'Ca hiện tại đã hoàn thành. Bạn có thể theo dõi phản hồi trong Bàn giao gửi.',
                action: 'Quay lại',
                onAction: _leave,
              )
            : Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    StaffCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const StaffBadge('CA ĐANG BÀN GIAO'),
                          const SizedBox(height: 12),
                          Text(
                            widget.buildingName,
                            style: const WfDashTextStyle.cardTitle(),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${widget.shift.title} · ${shiftSchedule(widget.shift)}',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const StaffNotice(
                      'Gửi biên bản sẽ kết thúc ca đang trực. Kiểm tra kỹ ca tiếp nhận trước khi gửi.',
                    ),
                    const StaffSection('Ca tiếp nhận'),
                    if (_loading) const LinearProgressIndicator(minHeight: 2),
                    if (_error != null) ...[
                      StaffNotice(_error!, error: true),
                      TextButton(
                        onPressed: _busy ? null : _load,
                        child: const Text('Tải lại danh sách ca'),
                      ),
                    ],
                    if (!_loading && _recipients.isEmpty && _error == null)
                      const StaffNotice(
                        'Chưa có ca tiếp nhận phù hợp. Liên hệ quản lý để được xếp ca.',
                      ),
                    DropdownButtonFormField<String>(
                      initialValue: _selected,
                      isExpanded: true,
                      decoration: staffInput('Chọn ca tiếp nhận'),
                      items: _recipients
                          .map(
                            (s) => DropdownMenuItem(
                              value: s.id,
                              child: Text(
                                '${s.title} · ${shiftSchedule(s)}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: _busy || _loading
                          ? null
                          : (v) => setState(() => _selected = v),
                      validator: (v) =>
                          v == null ? 'Vui lòng chọn ca tiếp nhận.' : null,
                    ),
                    const StaffSection('Nội dung / công việc còn lại'),
                    TextFormField(
                      controller: _notes,
                      enabled: !_busy,
                      minLines: 5,
                      maxLines: 10,
                      maxLength: 2000,
                      onChanged: (_) => setState(() {}),
                      decoration: staffInput('Ghi chú cho ca sau'),
                      validator: (v) => (v ?? '').trim().isEmpty
                          ? 'Vui lòng nhập nội dung bàn giao.'
                          : null,
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
      ),
    ),
  );
}
