import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/flow_ui.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/poi_gallery.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_poi_source.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_widgets.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_widgets.dart';

String _poiError(Object e) => e is PoiApiException
    ? e.message
    : 'Chưa thực hiện được thao tác. Vui lòng thử lại.';
String _label(List<PoiOption> items, String? id, String fallback) =>
    items.where((i) => i.id == id).firstOrNull?.name ?? fallback;

class StaffPoiDetailPage extends StatefulWidget {
  const StaffPoiDetailPage({
    super.key,
    required this.building,
    required this.poiId,
    required this.source,
    this.floors = const [],
    this.categories = const [],
  });
  final BuildingModel building;
  final String poiId;
  final BuildingPoiSource source;
  final List<PoiOption> floors, categories;
  @override
  State<StaffPoiDetailPage> createState() => _StaffPoiDetailPageState();
}

class _StaffPoiDetailPageState extends State<StaffPoiDetailPage> {
  BuildingPoi? _poi;
  String? _error;
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _poi = null;
    });
    try {
      final p = await widget.source.detail(widget.building.id, widget.poiId);
      if (p.id != widget.poiId) {
        throw const PoiApiException('Phản hồi không thuộc POI đã chọn.');
      }
      if (mounted) setState(() => _poi = p);
    } catch (e) {
      if (mounted) setState(() => _error = _poiError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => StaffScaffold(
    title: 'Chi tiết địa điểm',
    bottom: _loading || _poi == null
        ? null
        : FlowActionBar(
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: !_poi!.placed
                    ? null
                    : () => Navigator.push<void>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => Building3DPage(
                            building: widget.building,
                            enableStaffTools: true,
                            defaultRouteMode: RouteMode.fastest,
                            initialPoiId: _poi!.id,
                            initialSpaceId: _poi!.spaceId,
                          ),
                        ),
                      ),
                icon: const Icon(Icons.view_in_ar_outlined),
                label: const Text('Định vị POI trên bản đồ 3D'),
              ),
            ),
          ),
    background: 'atrium-corner-portrait.png',
    child: _loading
        ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
        : _poi == null || (_error != null && _poi == null)
        ? Padding(
            padding: const EdgeInsets.all(16),
            child: VisitorStateCard(
              icon: Icons.storefront_outlined,
              title: 'Chưa tải được POI',
              message: _error ?? 'Vui lòng thử lại.',
              action: 'Thử lại',
              onAction: _load,
            ),
          )
        : ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_poi!.metadata.images.isNotEmpty)
                PoiGallery(
                  radius: 16,
                  images: _poi!.metadata.images,
                  height: ((MediaQuery.sizeOf(context).width - 32) * .625)
                      .clamp(160, 280),
                ),
              const SizedBox(height: 16),
              StaffCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StaffBadge(
                      _poi!.statusLabel,
                      color: _poi!.status == 'VISIBLE'
                          ? WfDashColors.success
                          : WfDashSemantic.warningText,
                    ),
                    const SizedBox(height: 16),
                    Text(_poi!.name, style: WfDashType.pageTitle),
                    const SizedBox(height: 8),
                    Text(widget.building.name),
                    PoiMetadataLabel(metadata: _poi!.metadata),
                    const SizedBox(height: 8),
                    Text(
                      _label(
                        widget.floors,
                        _poi!.floorId,
                        'Tầng chưa có tên trong bản đồ xuất bản',
                      ),
                      style: const WfDashTextStyle.body(
                        color: WfDashColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _label(
                        widget.categories,
                        _poi!.categoryId,
                        'Chưa có tên danh mục',
                      ),
                    ),
                    if (_poi!.spaceName.isNotEmpty)
                      Text('Vị trí: ${_poi!.spaceName}'),
                  ],
                ),
              ),
              const StaffSection('Giới thiệu'),
              StaffCard(
                child: Text(
                  _poi!.description.isEmpty
                      ? 'Chưa có mô tả.'
                      : _poi!.description,
                ),
              ),
              const StaffSection('Giờ mở cửa'),
              StaffCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_poi!.openingHours.isEmpty)
                      const Text('Chưa cập nhật giờ mở cửa.'),
                    for (final entry in _poi!.openingHours.entries)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          '${poiDayLabel(entry.key)}: ${entry.value.isEmpty ? 'Đóng cửa' : entry.value.map((p) => p.join(' – ')).join(', ')}',
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
  );
}

const poiWeekDays = [
  'MONDAY',
  'TUESDAY',
  'WEDNESDAY',
  'THURSDAY',
  'FRIDAY',
  'SATURDAY',
  'SUNDAY',
];
String poiDayLabel(String key) {
  final normal = key.trim().toUpperCase();
  final names = [
    'Thứ hai',
    'Thứ ba',
    'Thứ tư',
    'Thứ năm',
    'Thứ sáu',
    'Thứ bảy',
    'Chủ nhật',
  ];
  final index = poiWeekDays.indexWhere(
    (day) => day == normal || day.substring(0, 3) == normal,
  );
  final number = int.tryParse(normal);
  if (index >= 0) return names[index];
  if (number != null && number >= 1 && number <= 7) return names[number - 1];
  if (['ALL', 'DAILY', 'EVERYDAY', '*'].contains(normal)) return 'Hằng ngày';
  return key;
}
