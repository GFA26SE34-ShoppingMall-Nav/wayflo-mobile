import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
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
  });
  final VisitorPoi poi;
  final BuildingModel? building;

  /// Where the heart is kept; the visitor's account unless a test gives another.
  final FavoritesSource? favorites;
  @override
  State<VisitorPoiDetailPage> createState() => _VisitorPoiDetailPageState();
}

class _VisitorPoiDetailPageState extends State<VisitorPoiDetailPage> {
  FavoritesSource get _favorites =>
      widget.favorites ?? AppDependencies.favorites;
  bool _saved = false, _ready = false, _saving = false, _opening = false;
  @override
  void initState() {
    super.initState();
    _readSaved();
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
            .get<Map<String, dynamic>>(
              '/api/v1/buildings/${widget.poi.buildingId}',
            );
        final data = response.data?['data'];
        if (data is! Map<String, dynamic>) throw StateError('Invalid building');
        building = BuildingModel.fromJson(data);
      }
      if (building.id != widget.poi.buildingId) {
        throw StateError('Invalid building');
      }
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => Building3DPage(
            building: building!,
            initialSpaceId: widget.poi.spaceId,
            initialPoiId: widget.poi.id,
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
    final poi = widget.poi;
    final canOpen =
        poi.buildingId?.isNotEmpty == true &&
        poi.spaceId?.isNotEmpty == true &&
        poi.placed;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Chi tiết địa điểm')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            height: 150,
            decoration: BoxDecoration(
              color: AppColors.surfaceSoft,
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(
              Icons.storefront_rounded,
              size: 64,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            poi.name,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            poi.locationLabel,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          const Text(
            'Giới thiệu',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            poi.description.trim().isEmpty
                ? 'Địa điểm chưa cập nhật mô tả.'
                : poi.description,
            style: const TextStyle(height: 1.6, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppColors.primaryDisabled,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: canOpen && !_opening ? _openMap : null,
            icon: _opening
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.view_in_ar_rounded),
            label: const Text('Xem trên bản đồ 3D'),
          ),
          if (!canOpen)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Chưa đủ thông tin tòa nhà và vị trí trên bản đồ để mở địa điểm này.',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              minimumSize: const Size(double.infinity, 50),
              side: const BorderSide(color: AppColors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: _ready && !_saving ? _save : null,
            icon: Icon(
              _saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            ),
            label: Text(_saved ? 'Bỏ lưu địa điểm' : 'Lưu địa điểm'),
          ),
          const SizedBox(height: 12),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.cloud_done_outlined,
                size: 16,
                color: AppColors.textMuted,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Địa điểm được lưu vào tài khoản của bạn.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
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
        ],
      ),
    );
  }
}
