import '../../building/presentation/widgets/building_sky_background.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import '../../building/presentation/widgets/store_catalog_backdrop.dart';
import '../../building/presentation/pages/building_poi_list_page.dart'
    show catalogFloorLabel;
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/favorites/data/favorites_source.dart';
import '../data/visitor_poi_source.dart';
import 'poi_incident_report_page.dart';
import 'poi_preview_content.dart';
import '../../building/data/models/building_review.dart';
import '../../building/presentation/widgets/building_reviews_section.dart';
import '../../reviews/presentation/visitor_review_pages.dart';
import '../../promotions/presentation/poi_promotions_section.dart';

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
    this.initialReviews,
    this.journeyTitle,
    this.onDirections,
    this.directionsLabel,
  });
  final VisitorPoi poi;
  final BuildingModel? building;
  final String? hours, categoryName, imageUrl;
  final Future<VisitorPoi> Function(VisitorPoi)? detailLoader;
  final BuildingReviewCollection? initialReviews;
  final String? journeyTitle, directionsLabel;
  final Future<void> Function()? onDirections;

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
  bool _expandedDescription = false;
  String? _detailError;
  BuildingReviewCollection _reviews = const BuildingReviewCollection(
    items: [],
    isMock: false,
  );
  String? _myReviewId;
  bool _deletingReview = false;
  VisitorPoi get _poi => _detail ?? widget.poi;
  @override
  void initState() {
    super.initState();
    if (widget.initialReviews != null) _reviews = widget.initialReviews!;
    _readSaved();
    if (widget.detailLoader != null ||
        widget.poi.buildingId?.isNotEmpty == true) {
      _loadDetail();
    }
    if (widget.initialReviews == null) _loadReviews();
  }

  Future<void> _loadReviews() async {
    final buildingId = widget.poi.buildingId;
    if (buildingId == null || buildingId.isEmpty) return;
    try {
      final source = AppDependencies.reviews;
      final reviews = await source.poiReviews(buildingId, widget.poi.id);
      Map<String, dynamic>? summary;
      try {
        summary = await source.poiSummary(buildingId, widget.poi.id);
      } catch (_) {
        // Public reviews still render when the signed-in summary is unavailable.
      }
      final rawMine = summary?['myReview'];
      final myReviewId = rawMine is Map
          ? rawMine['reviewId']?.toString()
          : null;
      final ordered = myReviewId == null
          ? reviews.items
          : [
              ...reviews.items.where((review) => review.id == myReviewId),
              ...reviews.items.where((review) => review.id != myReviewId),
            ];
      if (mounted) {
        setState(() {
          _myReviewId = myReviewId;
          _reviews = BuildingReviewCollection(
            items: ordered,
            isMock: reviews.isMock,
            totalCount:
                (summary?['ratingCount'] as num?)?.toInt() ??
                reviews.totalCount,
            ratingAverage:
                (summary?['ratingAvg'] as num?)?.toDouble() ??
                reviews.ratingAverage,
            loadNext: reviews.loadNext,
          );
        });
      }
    } catch (_) {
      // The rest of the POI detail stays available when reviews fail.
    }
  }

  Future<void> _editMyReview() async {
    final buildingId = widget.poi.buildingId;
    if (buildingId == null || buildingId.isEmpty) return;
    final mine = _reviews.items.where((review) => review.id == _myReviewId);
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => VisitorReviewComposerPage(
          buildingId: buildingId,
          poiId: widget.poi.id,
          placeName: _poi.name,
          initialRating: mine.isEmpty ? 5 : mine.first.stars,
        ),
      ),
    );
    if (changed == true) await _loadReviews();
  }

  Future<void> _writeReview() async {
    final buildingId = widget.poi.buildingId;
    if (buildingId == null || buildingId.isEmpty) return;
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => VisitorReviewComposerPage(
          buildingId: buildingId,
          poiId: widget.poi.id,
          placeName: _poi.name,
          initialRating: 5,
        ),
      ),
    );
    if (changed == true) await _loadReviews();
  }

  Future<void> _deleteMyReview() async {
    final reviewId = _myReviewId;
    if (reviewId == null || _deletingReview) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa đánh giá?'),
        content: const Text(
          'Đánh giá này sẽ bị xóa vĩnh viễn và không thể hoàn tác.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xóa đánh giá'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deletingReview = true);
    try {
      await AppDependencies.reviews.delete(reviewId);
      if (!mounted) return;
      AppTopNotification.showSuccess(context, 'Đã xóa đánh giá.');
      await _loadReviews();
    } catch (_) {
      if (mounted) {
        AppTopNotification.showError(
          context,
          'Chưa xóa được đánh giá. Vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _deletingReview = false);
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
            openDirectionsToInitialPoi: true,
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

  void _reportIncident() {
    final poi = _poi;
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PoiIncidentReportPage(
          poiId: poi.id,
          poiName: poi.name,
          buildingId: poi.buildingId,
          buildingName: poi.buildingName,
          floorName: poi.floorName,
        ),
      ),
    );
  }

  Future<void> _sharePlace() async {
    final poi = _poi;
    final location = [
      poi.buildingName,
      poi.floorName,
    ].whereType<String>().where((value) => value.trim().isNotEmpty).join(' · ');
    await Clipboard.setData(
      ClipboardData(text: [poi.name, location].where((s) => s.isNotEmpty).join('\n')),
    );
    if (mounted) {
      AppTopNotification.showSuccess(
        context,
        'Đã sao chép thông tin địa điểm.',
      );
    }
  }

  void _handlePlaceAction(_PoiPlaceAction action) {
    switch (action) {
      case _PoiPlaceAction.report:
        _reportIncident();
      case _PoiPlaceAction.share:
        _sharePlace();
    }
  }

  @override
  Widget build(BuildContext context) {
    final poi = _poi;
    final preview = PoiPreviewContent(
      widget.categoryName ?? poi.categoryName ?? '',
    );
    final location = [
      poi.buildingName,
      if (poi.floorName != null) catalogFloorLabel(poi.floorName!),
    ].whereType<String>().where((s) => s.trim().isNotEmpty).join(' · ');
    final images = <String>{
      if (widget.imageUrl?.trim().isNotEmpty == true) widget.imageUrl!.trim(),
      ...poi.metadata.images,
    }.toList();
    final canOpen =
        !_detailLoading &&
        _detailError == null &&
        poi.buildingId?.isNotEmpty == true &&
        poi.spaceId?.isNotEmpty == true &&
        poi.placed;
    return BuildingSkyBackground(
      child: DashVisitorScaffold(
        modern: true,
        background: null,
        backgroundColor: Colors.transparent,
        appBar: null,
        bottomNavigationBar: _PoiBottomActionBar(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            onPressed: canOpen && !_opening
                ? widget.onDirections ?? _openMap
                : null,
            icon: _opening
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.navigation_rounded, size: 18),
            label: Text(
              _opening
                  ? 'Đang mở bản đồ…'
                  : widget.directionsLabel ?? 'Chỉ đường đến đây',
            ),
          ),
        ),
        body: StoreCatalogBackdrop(
          plain: true,
          child: SafeArea(
            bottom: false,
            child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              if (widget.journeyTitle != null) ...[
                Text(
                  'Chặng 2 · Địa điểm tổ chức',
                  style: const TextStyle(
                    color: WfDashColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.journeyTitle!,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (_detailLoading) const LinearProgressIndicator(minHeight: 2),
              if (widget.journeyTitle != null &&
                  !_detailLoading &&
                  _detailError == null &&
                  !canOpen)
                const Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: Text(
                    'Địa điểm chưa có vị trí trên bản đồ trong nhà. Bạn vẫn có thể xem thông tin POI nhưng chưa thể chỉ đường đến đây.',
                    style: TextStyle(color: WfDashColors.textSecondary),
                  ),
                ),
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
              _PoiHero(
                images: images,
                onBack: () => Navigator.maybePop(context),
                onAction: _handlePlaceAction,
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(poi.name, style: WfDashType.pageTitle),
                              const SizedBox(height: 6),
                              PoiDetailRating(
                                rating: poi.metadata.rating,
                                count: poi.metadata.reviewCount,
                              ),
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
                    const Divider(height: 26),
                    _information(
                      Icons.location_on_outlined,
                      [
                        location.isEmpty ? poi.locationLabel : location,
                        widget.categoryName ?? poi.categoryName,
                      ].whereType<String>().where((s) => s.trim().isNotEmpty).join(' · '),
                    ),
                    const Divider(height: 22, indent: 34),
                    _hoursDisclosure(),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              _PoiSection(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Giới thiệu', style: WfDashType.cardTitle),
                    const SizedBox(height: 8),
                    Text(
                      poi.description.trim().isEmpty
                          ? preview.description
                          : poi.description,
                      maxLines: _expandedDescription ? null : 2,
                      overflow: _expandedDescription
                          ? null
                          : TextOverflow.ellipsis,
                      style: const WfDashTextStyle.body(
                        color: WfDashColors.textSecondary,
                      ),
                    ),
                    if (poi.description.trim().isEmpty)
                      const Text(
                        'Mô tả minh họa',
                        style: WfDashTextStyle.caption(
                          color: WfDashColors.textSecondary,
                        ),
                      ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          alignment: Alignment.centerLeft,
                        ),
                        onPressed: () => setState(
                          () => _expandedDescription = !_expandedDescription,
                        ),
                        child: Text(
                          _expandedDescription ? 'Thu gọn' : 'Xem thêm',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              _PoiSection(
                child: BuildingReviewsSection(
                  buildingName: poi.name,
                  reviews: _reviews,
                  myReviewId: _myReviewId,
                  onEditMyReview: _myReviewId == null ? null : _editMyReview,
                  onDeleteMyReview: _myReviewId == null || _deletingReview
                      ? null
                      : _deleteMyReview,
                  onWriteReview: _myReviewId == null
                      ? _writeReview
                      : _editMyReview,
                  hasOwnReview: _myReviewId != null,
                  minimalPreview: true,
                ),
              ),
              if (poi.buildingId?.isNotEmpty == true) ...[
                const SizedBox(height: 18),
                PoiPromotionsSection(
                  buildingId: poi.buildingId!,
                  poiId: poi.id,
                  poiName: poi.name,
                ),
              ],
              if (!canOpen && !_detailLoading) ...[
                const SizedBox(height: 16),
                const Text(
                  'Chưa đủ thông tin tòa nhà và vị trí trên bản đồ để mở địa điểm này.',
                  style: WfDashTextStyle.caption(
                    color: WfDashColors.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 16),
            ],
          ),
          ),
        ),
      ),
    );
  }

  Widget _hoursDisclosure() {
    final detail = PoiDetail(
      poiId: _poi.id,
      name: _poi.name,
      floorId: _poi.floorId ?? '',
      openingHours: _poi.openingHours,
    );
    final now = DateTime.now();
    final today = detail.hoursTextOn(now);
    final open = detail.isOpenAt(now);
    final status = open == true
        ? 'Đang mở cửa'
        : open == false
        ? 'Đã đóng cửa'
        : 'Hôm nay';
    final statusColor = open == true
        ? WfDashColors.success
        : open == false
        ? WfDashColors.danger
        : WfDashColors.textSecondary;
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 12),
      shape: const Border(),
      collapsedShape: const Border(),
      leading: const Icon(
        Icons.schedule_outlined,
        size: 22,
        color: WfDashColors.primary,
      ),
      title: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: today.isEmpty ? 'Chưa cập nhật giờ hôm nay' : status,
              style: TextStyle(
                color: statusColor,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (today.isNotEmpty)
              TextSpan(
                text: ' · $today',
                style: const TextStyle(
                  color: WfDashColors.textSecondary,
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                ),
              ),
          ],
        ),
      ),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            _hoursLabel,
            style: const TextStyle(
              fontSize: 14,
              color: WfDashColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _information(IconData icon, String value) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, color: WfDashColors.primary, size: 22),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          value,
          style: const WfDashTextStyle.body(color: WfDashColors.textSecondary),
        ),
      ),
    ],
  );
}

enum _PoiPlaceAction { report, share }

class _PoiHero extends StatelessWidget {
  const _PoiHero({
    required this.images,
    required this.onBack,
    required this.onAction,
  });

  final List<String> images;
  final VoidCallback onBack;
  final ValueChanged<_PoiPlaceAction> onAction;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      if (images.isEmpty)
        Container(
          height: (MediaQuery.sizeOf(context).width * .49).clamp(155, 225),
          decoration: BoxDecoration(
            color: WfDashColors.tint100,
            borderRadius: BorderRadius.circular(16),
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.storefront_outlined,
            size: 42,
            color: WfDashColors.textSecondary,
          ),
        )
      else
        PoiDetailGallery(
          photos: images.map((url) => BuildingPhoto(url)).toList(),
        ),
      Positioned(
        left: 12,
        top: 12,
        child: _HeroCircleButton(
          tooltip: 'Quay lại',
          icon: Icons.arrow_back_ios_new_rounded,
          onPressed: onBack,
        ),
      ),
      Positioned(
        right: 12,
        top: 12,
        child: Material(
          color: Colors.white,
          shape: const CircleBorder(),
          elevation: 1,
          child: PopupMenuButton<_PoiPlaceAction>(
            tooltip: 'Tùy chọn địa điểm',
            onSelected: onAction,
            icon: const Icon(Icons.more_horiz_rounded),
            position: PopupMenuPosition.under,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: _PoiPlaceAction.report,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.report_problem_outlined,
                    color: WfDashColors.danger,
                  ),
                  title: Text(
                    'Báo cáo sự cố',
                    style: TextStyle(color: WfDashColors.danger),
                  ),
                ),
              ),
              PopupMenuDivider(),
              PopupMenuItem(
                value: _PoiPlaceAction.share,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.ios_share_outlined),
                  title: Text('Chia sẻ địa điểm'),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class _HeroCircleButton extends StatelessWidget {
  const _HeroCircleButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: const CircleBorder(),
    elevation: 1,
    child: IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
    ),
  );
}

class _PoiSection extends StatelessWidget {
  const _PoiSection({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(2, 18, 2, 0),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: WfDashColors.tint100, width: 7)),
    ),
    child: child,
  );
}

class _PoiBottomActionBar extends StatelessWidget {
  const _PoiBottomActionBar({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: WfDashColors.cardBorder)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: child,
      ),
    ),
  );
}
