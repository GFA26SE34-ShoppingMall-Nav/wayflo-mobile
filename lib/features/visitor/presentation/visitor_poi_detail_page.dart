import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/core/widgets/flow_ui.dart';
import 'package:wayflo_mobile/core/widgets/map_poi_identity.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/poi_gallery.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/favorites/data/favorites_source.dart';
import '../data/visitor_poi_source.dart';
import 'poi_incident_report_page.dart';

class VisitorPoiDetailPage extends StatefulWidget {
  const VisitorPoiDetailPage({
    super.key,
    required this.poi,
    this.building,
    this.favorites,
    this.hours,
    this.categoryName,
    this.imageUrl,
    this.detailLoader,
  });
  final VisitorPoi poi;
  final BuildingModel? building;
  final String? hours, categoryName, imageUrl;
  final Future<VisitorPoi> Function(VisitorPoi)? detailLoader;

  /// Where the heart is kept; the visitor's account unless a test gives another.
  final FavoritesSource? favorites;
  @override
  State<VisitorPoiDetailPage> createState() => _VisitorPoiDetailPageState();
}

class _VisitorPoiDetailPageState extends State<VisitorPoiDetailPage> {
  FavoritesSource get _favorites =>
      widget.favorites ?? AppDependencies.favorites;
  bool _saved = false, _ready = false, _saving = false, _opening = false;
  VisitorPoi? _detail;
  bool _detailLoading = false;
  String? _detailError;
  VisitorPoi get _poi => _detail ?? widget.poi;
  @override
  void initState() {
    super.initState();
    _readSaved();
    if (widget.detailLoader != null ||
        widget.poi.buildingId?.isNotEmpty == true) {
      _loadDetail();
    }
  }

  Future<void> _loadDetail() async {
    if (_detailLoading) return;
    setState(() {
      _detailLoading = true;
      _detailError = null;
    });
    try {
      final detail =
          await (widget.detailLoader ??
              VisitorPoiSource(AppDependencies.dioClient.dio).detail)(
            widget.poi,
          );
      if (mounted) setState(() => _detail = detail);
    } catch (error) {
      if (mounted) {
        setState(
          () => _detailError = error is AppException
              ? error.message
              : 'Chưa tải được chi tiết địa điểm. Vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _detailLoading = false);
    }
  }

  String get _hoursLabel {
    if (widget.hours != null) return widget.hours!;
    const days = {
      'MONDAY': 'Thứ Hai',
      'TUESDAY': 'Thứ Ba',
      'WEDNESDAY': 'Thứ Tư',
      'THURSDAY': 'Thứ Năm',
      'FRIDAY': 'Thứ Sáu',
      'SATURDAY': 'Thứ Bảy',
      'SUNDAY': 'Chủ nhật',
      'MON': 'Thứ Hai',
      'TUE': 'Thứ Ba',
      'WED': 'Thứ Tư',
      'THU': 'Thứ Năm',
      'FRI': 'Thứ Sáu',
      'SAT': 'Thứ Bảy',
      'SUN': 'Chủ nhật',
    };
    return _poi.openingHours.isEmpty
        ? 'Chưa cập nhật'
        : _poi.openingHours.entries
              .map(
                (entry) =>
                    '${days[entry.key.toUpperCase()] ?? entry.key}: ${entry.value.isEmpty ? 'Đóng cửa' : entry.value.map((range) => range.join(' – ')).join(', ')}',
              )
              .join('\n');
  }

  Future<void> _readSaved() async {
    try {
      final ids = await _favorites.ids();
      if (mounted) {
        setState(() {
          _saved = ids.poiIds.contains(widget.poi.id);
          _ready = true;
        });
      }
    } catch (_) {
      if (mounted) {
        AppTopNotification.showError(context, 'Chưa đọc được địa điểm đã lưu.');
      }
    }
  }

  Future<void> _save() async {
    if (_saving || !_ready) return;
    setState(() => _saving = true);
    try {
      await _favorites.setPoi(widget.poi.id, !_saved);
      if (mounted) setState(() => _saved = !_saved);
    } catch (_) {
      if (mounted) {
        AppTopNotification.showError(
          context,
          'Không thể lưu địa điểm. Vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openMap() async {
    setState(() => _opening = true);
    try {
      var building = widget.building;
      if (building == null) {
        final response = await AppDependencies.dioClient.dio
            .get<Map<String, dynamic>>('/api/v1/buildings/${_poi.buildingId}');
        final data = response.data?['data'];
        if (data is! Map<String, dynamic>) throw StateError('Invalid building');
        building = BuildingModel.fromJson(data);
      }
      if (building.id != _poi.buildingId) {
        throw StateError('Invalid building');
      }
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => Building3DPage(
            building: building!,
            initialSpaceId: _poi.spaceId,
            initialPoiId: _poi.id,
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        AppTopNotification.showError(
          context,
          'Chưa mở được bản đồ tòa nhà. Vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final poi = _poi;
    final canOpen =
        !_detailLoading &&
        _detailError == null &&
        poi.buildingId?.isNotEmpty == true &&
        poi.spaceId?.isNotEmpty == true &&
        poi.placed;
    return DashVisitorScaffold(
      modern: true,
      background: 'app-soft-blue-portrait.png',
      appBar: AppBar(title: const Text('Chi tiết địa điểm')),
      bottomNavigationBar: FlowActionBar(
        child: FilledButton.icon(
          onPressed: canOpen && !_opening ? _openMap : null,
          icon: _opening
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.map_outlined),
          label: Text(_opening ? 'Đang mở bản đồ…' : 'Xem trên bản đồ 3D'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_detailLoading) const LinearProgressIndicator(minHeight: 2),
          if (_detailError != null) ...[
            Text(
              _detailError!,
              style: const WfDashTextStyle.caption(color: WfDashColors.danger),
            ),
            TextButton(
              onPressed: _loadDetail,
              child: const Text('Tải lại chi tiết'),
            ),
          ],
          if (poi.metadata.images.isNotEmpty ||
              widget.imageUrl?.trim().isNotEmpty == true)
            PoiGallery(
              images: widget.imageUrl == null
                  ? poi.metadata.images
                  : [
                      widget.imageUrl!,
                      ...poi.metadata.images.where(
                        (url) => url != widget.imageUrl,
                      ),
                    ],
              height: (MediaQuery.sizeOf(context).width * .50).clamp(160, 240),
              radius: 16,
            ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MapPoiIdentity(name: poi.name, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(poi.name, style: WfDashType.pageTitle),
                    PoiMetadataLabel(metadata: poi.metadata),
                  ],
                ),
              ),
              IconButton(
                tooltip: _saved ? 'Bỏ lưu địa điểm' : 'Lưu địa điểm',
                onPressed: _ready && !_saving ? _save : null,
                icon: Icon(
                  _saved
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _information(Icons.location_on_outlined, 'Vị trí', poi.locationLabel),
          _information(Icons.schedule_outlined, 'Giờ mở cửa', _hoursLabel),
          _information(
            Icons.category_outlined,
            'Danh mục',
            widget.categoryName ?? poi.categoryName ?? 'Chưa cập nhật',
          ),
          const Divider(height: 32),
          const Text('Giới thiệu', style: WfDashType.cardTitle),
          const SizedBox(height: 10),
          Text(
            poi.description.trim().isEmpty
                ? 'Địa điểm chưa cập nhật mô tả.'
                : poi.description,
            style: const WfDashTextStyle.body(
              color: WfDashColors.textSecondary,
            ),
          ),
          if (!canOpen && !_detailLoading) ...[
            const SizedBox(height: 16),
            const Text(
              'Chưa đủ thông tin tòa nhà và vị trí trên bản đồ để mở địa điểm này.',
              style: WfDashTextStyle.caption(color: WfDashColors.textSecondary),
            ),
          ],
          const Divider(height: 32),
          PoiIncidentReportButton(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => PoiIncidentReportPage(
                  poiId: poi.id,
                  poiName: poi.name,
                  buildingId: poi.buildingId,
                  buildingName: poi.buildingName,
                  floorName: poi.floorName,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _information(IconData icon, String title, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 9),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: WfDashColors.tint50,
            borderRadius: WfDashRadius.all,
          ),
          child: Icon(icon, color: WfDashColors.primary, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const WfDashTextStyle.button()),
              const SizedBox(height: 4),
              Text(
                value,
                style: const WfDashTextStyle.body(
                  color: WfDashColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
