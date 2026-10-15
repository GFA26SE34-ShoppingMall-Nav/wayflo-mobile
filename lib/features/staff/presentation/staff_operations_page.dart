import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:wayflo_mobile/core/widgets/sky_mobile_page.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/core/errors/route_notice.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/blocks/data/datasources/block_remote_data_source.dart';
import 'package:wayflo_mobile/features/blocks/data/models/block_models.dart';
import 'package:wayflo_mobile/features/blocks/presentation/controllers/staff_block_controller.dart';
import 'package:wayflo_mobile/features/blocks/presentation/widgets/quick_block_sheet.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_map_remote_data_source.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_widgets.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_widgets.dart';

/// Incidents and blocked walkways of the building: what is closed now, closing a room or a lift,
/// and lifting or extending the blocks the signed-in staff made.
class StaffOperationsPage extends StatefulWidget {
  const StaffOperationsPage({
    super.key,
    required this.building,
    required this.accountId,
    required this.onMap,
    this.blocks,
    this.map,
  });

  final BuildingModel building;
  final String accountId;
  final VoidCallback onMap;

  /// Replaced in tests.
  final BlockRemoteDataSource? blocks;
  final BuildingMapRemoteDataSource? map;

  @override
  State<StaffOperationsPage> createState() => _StaffOperationsPageState();
}

class _StaffOperationsPageState extends State<StaffOperationsPage> {
  late final StaffBlockController _controller = StaffBlockController(
    buildingId: widget.building.id,
    accountId: widget.accountId,
    blocks: widget.blocks ?? AppDependencies.blockRemoteDataSource,
    map: widget.map ?? AppDependencies.buildingMapRemoteDataSource,
  );
  String _filter = 'Tất cả';
  String? _floorId;

  @override
  void initState() {
    super.initState();
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _quickBlock() async {
    final message = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => QuickBlockSheet(controller: _controller),
    );
    if (message != null && mounted) {
      AppTopNotification.showInfo(context, message);
    }
  }

  Future<void> _detail(TemporaryBlock block) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => StaffBlockDetailPage(
          building: widget.building,
          controller: _controller,
          block: block,
          onMap: widget.onMap,
        ),
      ),
    );
  }

  List<TemporaryBlock> _visible(StaffBlockController c) => c.blocks
      .where(
        (b) =>
            (_floorId == null || b.floorId == _floorId) &&
            switch (_filter) {
              'Đang chặn' => b.phase == BlockPhase.inForce,
              'Sắp tới' => b.phase == BlockPhase.scheduled,
              'Của tôi' => c.isMine(b),
              _ => true,
            },
      )
      .toList();

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final c = _controller;
      final visible = _visible(c);
      return StaffScaffold(
        title: 'Sự cố & chặn lối đi',
        child: switch (c.status) {
          StaffBlockStatus.loading => const Center(
            child: CircularProgressIndicator(),
          ),
          StaffBlockStatus.error => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  StaffNotice(
                    c.errorMessage ?? 'Không tải được dữ liệu.',
                    error: true,
                  ),
                  const SizedBox(height: 12),
                  AppPrimaryButton(
                    text: 'Thử lại',
                    icon: Icons.refresh_rounded,
                    onPressed: c.load,
                  ),
                ],
              ),
            ),
          ),
          StaffBlockStatus.ready => RefreshIndicator(
            onRefresh: c.load,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                              '${c.blocks.where((b) => b.phase == BlockPhase.inForce).length} đang chặn',
                              color: AppColors.warning,
                            ),
                            StaffBadge(
                              '${c.blocks.where((b) => b.phase == BlockPhase.scheduled).length} sắp tới',
                            ),
                            StaffBadge(
                              '${c.blocks.where(c.isMine).length} của tôi',
                              color: AppColors.success,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppPrimaryButton(
                    text: 'Chặn phòng / thang',
                    icon: Icons.edit_road_outlined,
                    onPressed: _quickBlock,
                  ),
                  const StaffSection('Chặn tạm thời'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final f in [
                        'Tất cả',
                        'Đang chặn',
                        'Sắp tới',
                        'Của tôi',
                      ])
                        _chip(
                          f,
                          _filter == f,
                          () => setState(() => _filter = f),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _chip(
                        'Tất cả tầng',
                        _floorId == null,
                        () => setState(() => _floorId = null),
                      ),
                      for (final floor in c.floors)
                        _chip(
                          floor.name,
                          _floorId == floor.floorId,
                          () => setState(() => _floorId = floor.floorId),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (visible.isEmpty)
                    StaffCard(
                      child: Text(
                        c.blocks.isEmpty
                            ? 'Chưa có lối nào đang bị chặn'
                            : 'Không có khu vực phù hợp với bộ lọc.',
                      ),
                    ),
                  for (final block in visible)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _BlockTile(
                        block: block,
                        floorName: _floorName(c, block),
                        mine: c.isMine(block),
                        onTap: () => _detail(block),
                      ),
                    ),
                  const StaffSection('Kiểm tra trên bản đồ'),
                  VisitorPlaceTile(
                    title: 'Chọn POI trên bản đồ',
                    subtitle: 'Xem vị trí, lối đi và thông tin địa điểm',
                    icon: Icons.add_location_alt_outlined,
                    onTap: widget.onMap,
                  ),
                ],
              ),
            ),
          ),
        },
      );
    },
  );
}

String? _floorName(StaffBlockController c, TemporaryBlock block) {
  for (final floor in c.floors) {
    if (floor.floorId == block.floorId) return floor.name;
  }
  return null;
}

class _BlockTile extends StatelessWidget {
  const _BlockTile({
    required this.block,
    required this.floorName,
    required this.mine,
    required this.onTap,
  });

  final TemporaryBlock block;
  final String? floorName;
  final bool mine;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: SkyCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 52,
              height: 64,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF4E5),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                Icons.block_outlined,
                size: 28,
                color: _phaseColor(block),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    block.label,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      StaffBadge(_phaseLabel(block), color: _phaseColor(block)),
                      StaffBadge(block.target.label),
                      if (floorName != null) StaffBadge(floorName!),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    block.reason.label,
                    style: const TextStyle(
                      fontSize: 13,
                      color: WfColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${_timeText(block)}${mine ? ' · Do bạn tạo' : ''}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: WfColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: WfColors.actionPrimary,
              size: 22,
            ),
          ],
        ),
      ),
    ),
  );
}

String _phaseLabel(TemporaryBlock block) =>
    block.phase == BlockPhase.scheduled ? 'Sắp tới' : 'Đang chặn';

Color _phaseColor(TemporaryBlock block) =>
    block.phase == BlockPhase.scheduled ? AppColors.primary : AppColors.warning;

String _timeText(TemporaryBlock block) {
  final until = block.endTime;
  if (block.phase == BlockPhase.scheduled) {
    return 'Bắt đầu lúc ${RouteNotice.clockOf(block.startTime)}';
  }
  return until == null
      ? 'Tới khi được gỡ'
      : 'Tới ${RouteNotice.clockOf(until)}';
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

class StaffBlockDetailPage extends StatelessWidget {
  const StaffBlockDetailPage({
    super.key,
    required this.building,
    required this.controller,
    required this.block,
    required this.onMap,
  });

  final BuildingModel building;
  final StaffBlockController controller;
  final TemporaryBlock block;
  final VoidCallback onMap;

  Future<void> _act(
    BuildContext context,
    Future<String?> action,
    String done, {
    bool leave = false,
  }) async {
    final error = await action;
    if (!context.mounted) return;
    if (error != null) {
      AppTopNotification.showError(context, error);
      return;
    }
    AppTopNotification.showInfo(context, done);
    if (leave) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final mine = controller.isMine(block);
    return StaffScaffold(
      title: 'Chi tiết đoạn lối đi',
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StaffCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StaffBadge(_phaseLabel(block), color: _phaseColor(block)),
                  const SizedBox(height: 16),
                  Text(
                    block.label,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${building.name} · ${block.target.label}',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const StaffSection('Lý do & thời gian'),
            StaffCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    block.reason.label,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Text(_timeText(block)),
                  const SizedBox(height: 10),
                  Text(
                    mine
                        ? 'Người ghi nhận: bạn'
                        : 'Do đồng nghiệp hoặc quản lý tạo',
                  ),
                  if ((block.note ?? '').isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      block.note!,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        height: 1.6,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (mine) ...[
              AppPrimaryButton(
                text: 'Gia hạn thêm 1 giờ',
                icon: Icons.more_time_rounded,
                onPressed: () => _act(
                  context,
                  controller.extend(block, const Duration(hours: 1)),
                  'Đã gia hạn thêm 1 giờ.',
                  leave: true,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.lock_open_rounded),
                label: const Text('Gỡ chặn'),
                onPressed: () => _act(
                  context,
                  controller.lift(block),
                  'Đã gỡ chặn.',
                  leave: true,
                ),
              ),
              const SizedBox(height: 12),
            ],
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
}
