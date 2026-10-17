import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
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
    final top = MediaQuery.paddingOf(context).top;
    return DashVisitorTheme(
      background: 'app-soft-blue-portrait.png',
      child: DashVisitorScaffold(
        background: 'app-soft-blue-portrait.png',
        backgroundColor: WfDashColors.background,
        body: DiscoveryBackdrop(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Stack(
                  children: [
                    PoiGallery(
                      images: widget.imageUrl == null
                          ? poi.metadata.images
                          : [
                              widget.imageUrl!,
                              ...poi.metadata.images.where(
                                (url) => url != widget.imageUrl,
                              ),
                            ],
                      height: (MediaQuery.sizeOf(context).width * .625).clamp(
                        160,
                        280,
                      ),
                      radius: 0,
                    ),
                    Positioned(
                      top: top + 10,
                      left: 16,
                      child: Material(
                        color: Colors.white,
                        shape: const RoundedRectangleBorder(
                          borderRadius: WfDashRadius.all,
                        ),
                        child: IconButton(
                          tooltip: 'Quay lại',
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: -1,
                      child: Container(
                        height: 24,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  4,
                  16,
                  28 + MediaQuery.paddingOf(context).bottom,
                ),
                sliver: SliverList.list(
                  children: [
                    if (_detailLoading)
                      const LinearProgressIndicator(minHeight: 2),
                    if (_detailError != null) ...[
                      Text(
                        _detailError!,
                        style: const WfDashTextStyle.caption(
                          color: WfDashColors.danger,
                        ),
                      ),
                      TextButton(
                        onPressed: _loadDetail,
                        child: const Text('Tải lại chi tiết'),
                      ),
                    ],
                    Text(poi.name, style: WfDashType.pageTitle),
                    PoiMetadataLabel(metadata: poi.metadata),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 20,
                          color: WfDashColors.textSecondary,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            poi.locationLabel,
                            style: const WfDashTextStyle.body(
                              color: WfDashColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Text('Giới thiệu', style: WfDashType.cardTitle),
                    const SizedBox(height: 8),
                    Text(
                      poi.description.trim().isEmpty
                          ? 'Địa điểm chưa cập nhật mô tả.'
                          : poi.description,
                      style: const WfDashTextStyle.body(
                        color: WfDashColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: canOpen && !_opening ? _openMap : null,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (_opening)
                            const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          else
                            const Icon(Icons.map_outlined),
                          const SizedBox(width: 10),
                          const Flexible(
                            child: Text(
                              'Xem trên bản đồ 3D',
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Icon(Icons.arrow_forward_rounded),
                        ],
                      ),
                    ),
                    if (!canOpen && !_detailLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Text(
                          'Chưa đủ thông tin tòa nhà và vị trí trên bản đồ để mở địa điểm này.',
                          style: WfDashTextStyle.caption(
                            color: WfDashColors.textSecondary,
                          ),
                        ),
                      ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _ready && !_saving ? _save : null,
                      icon: Icon(
                        _saved
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                      ),
                      label: Text(_saved ? 'Bỏ lưu địa điểm' : 'Lưu địa điểm'),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(WfDashSpace.cardPadding),
                      decoration: BoxDecoration(
                        color: WfDashColors.tint100,
                        borderRadius: WfDashRadius.all,
                        border: Border.all(color: WfDashColors.cardBorder),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            _saved
                                ? Icons.cloud_done_outlined
                                : Icons.cloud_outlined,
                            color: WfDashColors.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _saved
                                      ? 'Đã lưu vào tài khoản của bạn'
                                      : 'Lưu lại để dễ tìm lần sau',
                                  style: const WfDashTextStyle.button(),
                                ),
                                const SizedBox(height: 3),
                                const Text(
                                  'Có thể xem lại trên mọi thiết bị.',
                                  style: WfDashTextStyle.caption(
                                    color: WfDashColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_saved)
                            const Icon(
                              Icons.check_circle_rounded,
                              color: WfDashColors.primary,
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                    const Divider(height: 32),
                    const Text('Thông tin khác', style: WfDashType.cardTitle),
                    const SizedBox(height: 10),
                    _information(
                      Icons.schedule_outlined,
                      'Giờ mở cửa',
                      _hoursLabel,
                    ),
                    _information(
                      Icons.category_outlined,
                      'Danh mục',
                      widget.categoryName ??
                          poi.categoryName ??
                          'Chưa cập nhật',
                    ),
                    const SizedBox(height: 10),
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
              ),
            ],
          ),
        ),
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
