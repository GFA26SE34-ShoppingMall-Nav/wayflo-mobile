import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/core/widgets/place_detail_primitives.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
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
      final next = !_saved;
      await _favorites.setPoi(widget.poi.id, next);
      if (mounted) {
        setState(() => _saved = next);
        AppTopNotification.showSuccess(
          context,
          next ? 'Đã lưu địa điểm.' : 'Đã bỏ lưu địa điểm.',
        );
      }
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
      ClipboardData(
        text: [poi.name, location].where((s) => s.isNotEmpty).join('\n'),
      ),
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
    return DashVisitorScaffold(
      modern: true,
      background: null,
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Chi tiết địa điểm'),
        centerTitle: true,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        actions: [
          PopupMenuButton<_PoiPlaceAction>(
            tooltip: 'Tùy chọn địa điểm',
            onSelected: _handlePlaceAction,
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
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          28 + MediaQuery.paddingOf(context).bottom,
        ),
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
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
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
              style: const WfDashTextStyle.caption(color: WfDashColors.danger),
            ),
            TextButton(
              onPressed: _loadDetail,
              child: const Text('Tải lại chi tiết'),
            ),
          ],
          _PoiHero(images: images),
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
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          PlaceDetailExpandableIntro(
            description: poi.description.trim().isEmpty
                ? preview.description
                : poi.description,
            expanded: _expandedDescription,
            onToggle: () =>
                setState(() => _expandedDescription = !_expandedDescription),
            helper: poi.description.trim().isEmpty ? 'Mô tả minh họa' : null,
          ),
          const SizedBox(height: 18),
          _PoiMetaStrip(
            location: location.isEmpty ? poi.locationLabel : location,
            hours: _todayHoursLabel(),
          ),
          _hoursDisclosure(),
          const SizedBox(height: 18),
          _PoiActions(
            loading: _opening,
            directionsLabel: widget.directionsLabel ?? 'Chỉ đường',
            onDirections: canOpen && !_opening
                ? widget.onDirections ?? _openMap
                : null,
            saved: _saved,
            saving: _saving,
            onSave: _ready && !_saving ? _save : null,
            onShare: _sharePlace,
          ),
          if (poi.buildingId?.isNotEmpty == true) ...[
            const SizedBox(height: 28),
            PoiPromotionsSection(
              buildingId: poi.buildingId!,
              poiId: poi.id,
              poiName: poi.name,
            ),
          ],
          const SizedBox(height: 24),
          BuildingReviewsSection(
            buildingName: poi.name,
            reviews: _reviews,
            myReviewId: _myReviewId,
            onEditMyReview: _myReviewId == null ? null : _editMyReview,
            onDeleteMyReview: _myReviewId == null || _deletingReview
                ? null
                : _deleteMyReview,
            onWriteReview: _myReviewId == null ? _writeReview : _editMyReview,
            hasOwnReview: _myReviewId != null,
            minimalPreview: true,
          ),
          if (!canOpen && !_detailLoading) ...[
            const SizedBox(height: 16),
            const Text(
              'Chưa đủ thông tin tòa nhà và vị trí trên bản đồ để mở địa điểm này.',
              style: WfDashTextStyle.caption(color: WfDashColors.textSecondary),
            ),
          ],
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  PoiDetail get _poiHours => PoiDetail(
    poiId: _poi.id,
    name: _poi.name,
    floorId: _poi.floorId ?? '',
    openingHours: _poi.openingHours,
  );

  String _todayHoursLabel() {
    final detail = _poiHours;
    final now = DateTime.now();
    final today = detail.hoursTextOn(now);
    final open = detail.isOpenAt(now);
    final status = open == true
        ? 'Đang mở'
        : open == false
        ? 'Đã đóng'
        : 'Hôm nay';
    return today.isEmpty ? 'Chưa cập nhật giờ mở cửa' : '$status · $today';
  }

  Widget _hoursDisclosure() {
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(left: 29, bottom: 10),
      shape: const Border(),
      collapsedShape: const Border(),
      leading: const Icon(
        Icons.schedule_outlined,
        size: 20,
        color: WfDashColors.primary,
      ),
      title: const Text(
        'Xem giờ mở cửa trong tuần',
        style: TextStyle(
          color: WfDashColors.textSecondary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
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
}

enum _PoiPlaceAction { report, share }

class _PoiHero extends StatelessWidget {
  const _PoiHero({required this.images});

  final List<String> images;

  @override
  Widget build(BuildContext context) => images.isEmpty
      ? Container(
          height: (MediaQuery.sizeOf(context).width * .45).clamp(150, 205),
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
      : PoiDetailGallery(
          photos: images.map((url) => BuildingPhoto(url)).toList(),
        );
}

class _PoiMetaStrip extends StatelessWidget {
  const _PoiMetaStrip({required this.location, required this.hours});

  final String location, hours;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(WayFloTokens.space12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: WayFloTokens.radiusCard,
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: LayoutBuilder(
      builder: (context, bounds) {
        final largeText = MediaQuery.textScalerOf(context).scale(14) > 18;
        final place = _PoiMetaItem(
          icon: Icons.location_on_outlined,
          text: location,
        );
        final schedule = _PoiMetaItem(
          icon: Icons.schedule_outlined,
          text: hours,
        );
        if (bounds.maxWidth < 340 || largeText) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [place, const SizedBox(height: 12), schedule],
          );
        }
        return Row(
          children: [
            Expanded(flex: 3, child: place),
            Container(
              width: 1,
              height: 28,
              margin: const EdgeInsets.symmetric(horizontal: 12),
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
            Expanded(flex: 2, child: schedule),
          ],
        );
      },
    ),
  );
}

class _PoiMetaItem extends StatelessWidget {
  const _PoiMetaItem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
      const SizedBox(width: 9),
      Expanded(
        child: Text(
          text,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    ],
  );
}

class _PoiActions extends StatelessWidget {
  const _PoiActions({
    required this.loading,
    required this.directionsLabel,
    required this.onDirections,
    required this.saved,
    required this.saving,
    required this.onSave,
    required this.onShare,
  });

  final bool loading, saved, saving;
  final String directionsLabel;
  final VoidCallback? onDirections, onSave;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final largeText = MediaQuery.textScalerOf(context).scale(14) > 19;
      final directions = FilledButton.icon(
        onPressed: onDirections,
        icon: loading
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.near_me_outlined, size: 20),
        label: Text(loading ? 'Đang mở…' : directionsLabel),
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, WayFloTokens.controlHeight),
          shape: const RoundedRectangleBorder(
            borderRadius: WayFloTokens.radiusButton,
          ),
          elevation: 0,
        ),
      );
      final save = Tooltip(
        message: saved ? 'Bỏ lưu địa điểm' : 'Lưu địa điểm',
        child: OutlinedButton.icon(
          onPressed: onSave,
          icon: Icon(
            saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            size: 20,
          ),
          label: Text(saving ? 'Đang lưu…' : (saved ? 'Đã lưu' : 'Lưu')),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, WayFloTokens.controlHeight),
            foregroundColor: Theme.of(context).colorScheme.primary,
            side: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
            shape: const RoundedRectangleBorder(
              borderRadius: WayFloTokens.radiusButton,
            ),
          ),
        ),
      );
      final share = IconButton.filledTonal(
        tooltip: 'Chia sẻ địa điểm',
        onPressed: onShare,
        icon: const Icon(Icons.ios_share_outlined, size: 20),
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: Theme.of(context).colorScheme.primary,
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          shape: const RoundedRectangleBorder(
            borderRadius: WayFloTokens.radiusControl,
          ),
        ),
      );
      if (bounds.maxWidth < 330 || largeText) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            directions,
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: save),
                const SizedBox(width: 8),
                share,
              ],
            ),
          ],
        );
      }
      return Row(
        children: [
          Expanded(child: directions),
          const SizedBox(width: 10),
          Expanded(child: save),
          const SizedBox(width: 8),
          share,
        ],
      );
    },
  );
}
