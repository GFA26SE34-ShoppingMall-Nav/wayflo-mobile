import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/staff/data/staff_block_demo.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_widgets.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_shift_pages.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_widgets.dart';

class StaffOperationsPage extends StatefulWidget {
  const StaffOperationsPage({
    super.key,
    required this.building,
    required this.onMap,
  });
  final BuildingModel building;
  final VoidCallback onMap;
  @override
  State<StaffOperationsPage> createState() => _StaffOperationsPageState();
}

class _StaffOperationsPageState extends State<StaffOperationsPage> {
  final _items = createStaffBlockDemos();
  String _filter = 'Tất cả', _floor = 'Tất cả tầng';
  void _openMap() {
    Navigator.pop(context);
    widget.onMap();
  }

  Future<void> _proposal({StaffBlockDemo? current}) async {
    final result = await Navigator.push<StaffBlockDemo>(
      context,
      MaterialPageRoute(
        builder: (_) => StaffBlockProposalPage(
          building: widget.building,
          current: current,
          cases: List.unmodifiable(_items),
        ),
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      final index = _items.indexWhere((i) => i.id == result.id);
      if (index < 0) {
        _items.insert(0, result);
      } else {
        _items[index] = result;
      }
      _filter = 'Chờ duyệt';
      _floor = 'Tất cả tầng';
    });
  }

  Future<void> _detail(StaffBlockDemo item) async {
    final result = await Navigator.push<StaffBlockDemo>(
      context,
      MaterialPageRoute(
        builder: (_) => StaffBlockDetailPage(
          building: widget.building,
          item: item,
          cases: List.unmodifiable(_items),
          onMap: widget.onMap,
        ),
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      final index = _items.indexWhere((i) => i.id == result.id);
      if (index >= 0) _items[index] = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    final visible = _items
        .where(
          (i) =>
              (_floor == 'Tất cả tầng' || i.area.floor == _floor) &&
              switch (_filter) {
                'Đang chặn' => i.isBlocked,
                'Chờ duyệt' => i.pending,
                'Đã mở lại' => i.status == DemoBlockStatus.reopened,
                _ => true,
              },
        )
        .toList();
    return StaffScaffold(
      title: 'Sự cố & chặn lối đi',
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const StaffNotice(
              'Demo · POI, vị trí và tình trạng bên dưới là minh họa, không phải dữ liệu thật của tòa nhà. Không thay đổi tuyến chỉ đường.',
            ),
            const SizedBox(height: 16),
            StaffCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.building.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      StaffBadge(
                        '${_items.where((i) => i.isBlocked).length} đang chặn',
                        color: AppColors.warning,
                      ),
                      StaffBadge(
                        '${_items.where((i) => i.pending).length} chờ duyệt',
                      ),
                      StaffBadge(
                        '${_items.where((i) => i.status == DemoBlockStatus.reopened).length} đã mở lại',
                        color: AppColors.success,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppPrimaryButton(
              text: 'Tạo đề xuất chặn / mở lại',
              icon: Icons.edit_road_outlined,
              onPressed: () => _proposal(),
            ),
            const StaffSection('Khu vực cần theo dõi'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final f in [
                  'Tất cả',
                  'Đang chặn',
                  'Chờ duyệt',
                  'Đã mở lại',
                ])
                  _chip(f, _filter == f, () => setState(() => _filter = f)),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final f in ['Tất cả tầng', 'Tầng 1', 'Tầng 2', 'Tầng 3'])
                  _chip(f, _floor == f, () => setState(() => _floor = f)),
              ],
            ),
            const SizedBox(height: 16),
            if (visible.isEmpty)
              const StaffCard(
                child: Text('Không có khu vực phù hợp với bộ lọc.'),
              ),
            for (final item in visible)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => _detail(item),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              StaffBadge(
                                item.statusLabel,
                                color: _statusColor(item),
                              ),
                              StaffBadge(item.area.floor),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            item.reason,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Trước ${item.area.fromPoi}',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${item.area.zone}\n${item.area.segment}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                              height: 1.6,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            item.scope,
                            style: const TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.time,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.primary,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            const StaffSection('Báo cáo tại POI thật'),
            VisitorPlaceTile(
              title: 'Chọn POI trên bản đồ',
              subtitle: 'Mở chi tiết POI → Báo cáo sự cố → Thêm ảnh',
              icon: Icons.add_location_alt_outlined,
              onTap: _openMap,
            ),
          ],
        ),
      ),
    );
  }
}

Widget _chip(String label, bool selected, VoidCallback tap) => ChoiceChip(
  label: Text(label),
  selected: selected,
  selectedColor: AppColors.primary,
  backgroundColor: AppColors.surface,
  checkmarkColor: Colors.white,
  labelStyle: TextStyle(
    fontSize: 12,
    color: selected ? Colors.white : AppColors.textSecondary,
  ),
  onSelected: (_) => tap(),
);
Color _statusColor(StaffBlockDemo item) => switch (item.status) {
  DemoBlockStatus.active => AppColors.warning,
  DemoBlockStatus.reopened => AppColors.success,
  _ => AppColors.primary,
};

class StaffBlockDetailPage extends StatelessWidget {
  const StaffBlockDetailPage({
    super.key,
    required this.building,
    required this.item,
    required this.cases,
    required this.onMap,
  });
  final BuildingModel building;
  final StaffBlockDemo item;
  final List<StaffBlockDemo> cases;
  final VoidCallback onMap;
  @override
  Widget build(BuildContext context) => StaffScaffold(
    title: 'Chi tiết đoạn lối đi',
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const StaffNotice(
            'Vị trí minh họa · Chưa liên kết POI/route edge thật. Mốc đầu và mốc cuối bên dưới không phải bản đồ định vị.',
          ),
          const SizedBox(height: 16),
          StaffCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StaffBadge(item.statusLabel, color: _statusColor(item)),
                const SizedBox(height: 16),
                Text(
                  item.reason,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '${building.name} · ${item.area.floor}',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const StaffSection('Chặn ở đoạn nào?'),
          StaffCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.area.zone,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                _landmark(
                  Icons.storefront_outlined,
                  'Mốc đầu',
                  item.area.fromPoi,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: StaffNotice(item.scope, error: item.isBlocked),
                ),
                _landmark(
                  Icons.location_on_outlined,
                  'Mốc cuối',
                  item.area.toPoi,
                ),
                const Divider(height: 28),
                Text(item.area.position, style: const TextStyle(height: 1.6)),
              ],
            ),
          ),
          const StaffSection('Ảnh hưởng & lối đi thay thế'),
          StaffCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.impact, style: const TextStyle(height: 1.6)),
                const SizedBox(height: 12),
                _landmark(
                  Icons.alt_route_rounded,
                  'Lối thay thế · minh họa',
                  item.area.alternative,
                ),
              ],
            ),
          ),
          const StaffSection('Thời gian & ghi chú'),
          StaffCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.time),
                const SizedBox(height: 10),
                Text('Người ghi nhận: ${item.reporter}'),
                const SizedBox(height: 10),
                Text(
                  item.note,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (item.status == DemoBlockStatus.active)
            AppPrimaryButton(
              text: 'Đề xuất mở lại đoạn này',
              icon: Icons.lock_open_rounded,
              onPressed: () async {
                final result = await Navigator.push<StaffBlockDemo>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => StaffBlockProposalPage(
                      building: building,
                      current: item,
                      cases: cases,
                    ),
                  ),
                );
                if (context.mounted && result != null) {
                  Navigator.pop(context, result);
                }
              },
            ),
          if (item.pending)
            const StaffNotice(
              'Đang chờ duyệt trong kịch bản demo. Staff không trực tiếp mở/chặn đoạn đường.',
            ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.map_outlined),
            label: const Text('Mở bản đồ để kiểm tra'),
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
              onMap();
            },
          ),
        ],
      ),
    ),
  );
}

Widget _landmark(IconData icon, String title, String value) => Row(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Icon(icon, color: AppColors.primary, size: 22),
    const SizedBox(width: 12),
    Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w700, height: 1.5),
          ),
        ],
      ),
    ),
  ],
);

class StaffBlockProposalPage extends StatefulWidget {
  const StaffBlockProposalPage({
    super.key,
    required this.building,
    required this.cases,
    this.current,
  });
  final BuildingModel building;
  final List<StaffBlockDemo> cases;
  final StaffBlockDemo? current;
  @override
  State<StaffBlockProposalPage> createState() => _StaffBlockProposalPageState();
}

class _StaffBlockProposalPageState extends State<StaffBlockProposalPage> {
  final _form = GlobalKey<FormState>();
  final _reason = TextEditingController(),
      _position = TextEditingController(),
      _alternative = TextEditingController();
  late bool _block = widget.current == null;
  StaffBlockArea? _area;
  String _scope = 'Chặn toàn bộ đoạn';
  TimeOfDay? _start, _end;
  bool _confirmed = false,
      _dirty = false,
      _allowLeave = false,
      _leaving = false;
  @override
  void initState() {
    super.initState();
    if (widget.current != null) _select(widget.current!.area);
  }

  void _select(StaffBlockArea area) {
    _area = area;
    _position.text = area.position;
    _alternative.text = area.alternative;
  }

  @override
  void dispose() {
    _reason.dispose();
    _position.dispose();
    _alternative.dispose();
    super.dispose();
  }

  Future<void> _leave() async {
    if (_leaving) return;
    _leaving = true;
    final leave =
        !_dirty ||
        await staffConfirm(
          context,
          'Bỏ đề xuất mẫu?',
          'Nội dung đang nhập chưa được lưu.',
        );
    _leaving = false;
    if (!mounted || !leave) return;
    setState(() => _allowLeave = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context);
    });
  }

  Future<void> _choose() async {
    final areas = _block
        ? staffDemoAreas.where(
            (a) => !widget.cases.any(
              (c) => c.area.id == a.id && (c.isBlocked || c.pending),
            ),
          )
        : widget.cases
              .where((c) => c.status == DemoBlockStatus.active)
              .map((c) => c.area);
    final chosen = await showModalBottomSheet<StaffBlockArea>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(ctx).height * .7,
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Chọn đoạn lối đi · Demo',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    if (areas.isEmpty)
                      const StaffNotice(
                        'Chưa có đoạn phù hợp. Các đoạn đang chờ duyệt không thể tạo đề xuất trùng.',
                      ),
                    for (final a in areas)
                      VisitorPlaceTile(
                        title: '${a.floor} · Trước ${a.fromPoi}',
                        subtitle: '${a.zone}\n${a.segment}',
                        icon: Icons.route_outlined,
                        onTap: () => Navigator.pop(ctx, a),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (mounted && chosen != null) {
      setState(() {
        _select(chosen);
        _dirty = true;
      });
    }
  }

  Future<void> _pickTime(bool start) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: (start ? _start : _end) ?? TimeOfDay.now(),
    );
    if (mounted && picked != null) {
      setState(() {
        if (start) {
          _start = picked;
        } else {
          _end = picked;
        }
        _dirty = true;
      });
    }
  }

  String _time(TimeOfDay? t) => t == null
      ? 'Chọn giờ'
      : '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  void _submit() {
    FocusScope.of(context).unfocus();
    if (!(_form.currentState?.validate() ?? false)) return;
    final current = widget.cases
        .where(
          (c) => c.area.id == _area!.id && c.status == DemoBlockStatus.active,
        )
        .firstOrNull;
    if (!_block && current == null) return;
    final result = StaffBlockDemo(
      id: _block
          ? 'demo-proposal-${DateTime.now().microsecondsSinceEpoch}'
          : current!.id,
      area: StaffBlockArea(
        id: _area!.id,
        floor: _area!.floor,
        zone: _area!.zone,
        fromPoi: _area!.fromPoi,
        toPoi: _area!.toPoi,
        position: _position.text.trim(),
        alternative: _alternative.text.trim(),
      ),
      reason: _block ? _reason.text.trim() : current!.reason,
      scope: _block ? _scope : current!.scope,
      time: _block
          ? 'Hôm nay ${_time(_start)} – ${_time(_end)} · Demo'
          : current!.time,
      reporter: 'Bạn · Đề xuất mẫu',
      impact: _block ? 'Đang chờ duyệt, chưa áp dụng chặn.' : current!.impact,
      status: _block
          ? DemoBlockStatus.pendingBlock
          : DemoBlockStatus.pendingOpen,
      note: _reason.text.trim(),
    );
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xem trước đề xuất mẫu'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_block ? 'Chặn' : 'Mở lại'} · ${_area!.floor}\n${_area!.segment}',
              ),
              const SizedBox(height: 12),
              Text(_position.text.trim()),
              const SizedBox(height: 12),
              const Text(
                'Chỉ thêm vào danh sách demo của màn hình này. Chưa gửi cho quản lý, chưa đổi tuyến đường và không lưu khi đóng màn hình.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Sửa tiếp'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() => _allowLeave = true);
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) Navigator.pop(context, result);
              });
            },
            child: const Text('Thêm vào demo'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _allowLeave || !_dirty,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _leave();
    },
    child: StaffScaffold(
      title: 'Đề xuất chặn / mở lại',
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const StaffNotice(
                'Demo · Staff gửi đề xuất để quản lý duyệt, không trực tiếp chặn hoặc mở đường. Không chặn lối thoát hiểm.',
              ),
              const SizedBox(height: 16),
              StaffCard(
                child: Text(
                  widget.building.name,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const StaffSection('1. Thao tác'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final block in [true, false])
                    _chip(
                      block ? 'Chặn lối đi' : 'Mở lại lối đi',
                      _block == block,
                      () => setState(() {
                        _block = block;
                        _area = null;
                        _confirmed = false;
                        _position.clear();
                        _alternative.clear();
                        _dirty = true;
                      }),
                    ),
                ],
              ),
              const StaffSection('2. Vị trí cụ thể'),
              FormField<StaffBlockArea>(
                validator: (_) =>
                    _area == null ? 'Vui lòng chọn đoạn lối đi.' : null,
                builder: (field) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    VisitorPlaceTile(
                      title: _area == null
                          ? 'Chọn tầng & đoạn trước POI'
                          : '${_area!.floor} · Trước ${_area!.fromPoi}',
                      subtitle:
                          _area?.segment ??
                          'Chọn mốc đầu → mốc cuối trong dữ liệu demo',
                      icon: Icons.add_location_alt_outlined,
                      onTap: _choose,
                    ),
                    if (field.hasError)
                      Text(
                        field.errorText!,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              TextFormField(
                controller: _position,
                maxLength: 300,
                minLines: 2,
                maxLines: 4,
                decoration: staffInput('Chính xác ở khúc nào?'),
                onChanged: (_) => setState(() => _dirty = true),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? 'Mô tả vị trí trước / cạnh POI.'
                    : null,
              ),
              if (_block) ...[
                const StaffSection('3. Phạm vi & thời gian'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final scope in [
                      'Chặn toàn bộ đoạn',
                      'Hạn chế một bên',
                    ])
                      _chip(
                        scope,
                        _scope == scope,
                        () => setState(() {
                          _scope = scope;
                          _dirty = true;
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                FormField<String>(
                  validator: (_) {
                    if (_start == null || _end == null) {
                      return 'Chọn giờ bắt đầu và dự kiến kết thúc trong hôm nay.';
                    }
                    if (_end!.hour * 60 + _end!.minute <=
                        _start!.hour * 60 + _start!.minute) {
                      return 'Giờ kết thúc phải sau giờ bắt đầu.';
                    }
                    return null;
                  },
                  builder: (field) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton(
                            onPressed: () => _pickTime(true),
                            child: Text('Từ ${_time(_start)}'),
                          ),
                          OutlinedButton(
                            onPressed: () => _pickTime(false),
                            child: Text('Đến ${_time(_end)}'),
                          ),
                        ],
                      ),
                      const Text(
                        'Trong hôm nay · Giờ dự kiến, chưa áp dụng thực tế.',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (field.hasError)
                        Text(
                          field.errorText!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const StaffSection('Lý do & lối đi thay thế'),
              TextFormField(
                controller: _reason,
                minLines: 3,
                maxLines: 6,
                maxLength: 1000,
                decoration: staffInput(
                  _block ? 'Lý do cần chặn' : 'Kết quả kiểm tra để mở lại',
                ),
                onChanged: (_) => setState(() => _dirty = true),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? 'Vui lòng nhập lý do / kết quả kiểm tra.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _alternative,
                minLines: 2,
                maxLines: 5,
                maxLength: 500,
                decoration: staffInput('Hướng đi thay thế / lưu ý tiếp cận'),
                onChanged: (_) => setState(() => _dirty = true),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? 'Nhập hướng đi hoặc lưu ý để khách dễ hiểu.'
                    : null,
              ),
              const SizedBox(height: 16),
              FormField<bool>(
                validator: (_) => !_confirmed
                    ? 'Xác nhận kiểm tra an toàn trước khi tiếp tục.'
                    : null,
                builder: (field) => Column(
                  children: [
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _confirmed,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(
                        _block
                            ? 'Đã kiểm tra lối thay thế và không ảnh hưởng lối thoát hiểm.'
                            : 'Đã kiểm tra đoạn đường thông thoáng, đủ an toàn để đề xuất mở lại.',
                        style: const TextStyle(fontSize: 12),
                      ),
                      onChanged: (v) => setState(() {
                        _confirmed = v ?? false;
                        _dirty = true;
                      }),
                    ),
                    if (field.hasError)
                      Text(
                        field.errorText!,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              AppPrimaryButton(
                text: 'Xem trước đề xuất mẫu',
                icon: Icons.preview_outlined,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
