import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/core/widgets/approved_entry_background.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/app_sheet_handle.dart';
import 'package:flutter/services.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/core/widgets/place_detail_primitives.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/profile/domain/models/user_account.dart';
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
import 'poi_events_section.dart';
import '../../promotions/data/promotion_source.dart';
import '../data/visitor_event_source.dart';

class VisitorPoiDetailPage extends StatefulWidget {
  const VisitorPoiDetailPage({
    super.key,
    required this.poi,
    this.building,
    this.favorites,
    this.hours,
    this.categoryName,
    this.imageUrl,
    this.previewPhoto,
    this.detailLoader,
    this.initialReviews,
    this.journeyTitle,
    this.onDirections,
    this.directionsLabel,
    this.sheetScrollController,
    this.sheetLoading = false,
    this.onSheetReady,
    this.sheetError,
    this.onSheetRetry,
    this.clock,
    this.mapsUrl,
    this.onOpenMaps,
  });
  final VisitorPoi poi;
  final BuildingModel? building;
  final String? hours, categoryName, imageUrl;
  final Future<String?>? previewPhoto;
  final Future<VisitorPoi> Function(VisitorPoi)? detailLoader;
  final BuildingReviewCollection? initialReviews;
  final String? journeyTitle, directionsLabel;
  final Future<void> Function()? onDirections;
  final ScrollController? sheetScrollController;
  final bool sheetLoading;
  final VoidCallback? onSheetReady;
  final String? sheetError;
  final VoidCallback? onSheetRetry;
  final DateTime Function()? clock;
  final String? mapsUrl;
  final ValueChanged<String>? onOpenMaps;

  /// Where the heart is kept; the visitor's account unless a test gives another.
  final FavoritesSource? favorites;
  @override
  State<VisitorPoiDetailPage> createState() => _VisitorPoiDetailPageState();
}

class _VisitorPoiDetailPageState extends State<VisitorPoiDetailPage> {
  FavoritesSource get _favorites =>
      widget.favorites ?? AppDependencies.favorites;
  bool _saved = false, _ready = false, _saving = false, _opening = false;
  final _scroll = ScrollController();
  bool _collapsed = false;
  VisitorPoi? _detail;
  bool _detailLoading = false;
  bool _expandedDescription = false;
  String? _detailError;
  BuildingReviewCollection _reviews = const BuildingReviewCollection(
    items: [],
    isMock: false,
  );
  String? _myReviewId;
  bool _reviewsLoading = false;
  String? _reviewsError;
  bool _deletingReview = false;
  UserAccount? _currentAccount;
  VisitorPoi get _poi => _detail ?? widget.poi;
  late Future<void> _initialData;
  Future<List<StorePromotion>>? _promotions;
  Future<List<VisitorEvent>>? _events;
  bool _contentReady = false;

  BuildingModel get _building =>
      widget.building ??
      BuildingModel(
        id: widget.poi.buildingId!,
        name: widget.poi.buildingName ?? '',
        address: '',
        latitude: null,
        longitude: null,
      );
  @override
  void initState() {
    super.initState();
    _scroll.addListener(_updateHeader);
    if (widget.initialReviews != null) _reviews = widget.initialReviews!;
    _readSaved();
    _loadCurrentAccount();
    final pending = <Future<void>>[];
    if (widget.sheetScrollController == null &&
        (widget.detailLoader != null ||
            widget.poi.buildingId?.isNotEmpty == true)) {
      pending.add(_loadDetail());
    }
    if (widget.initialReviews == null) {
      pending.add(_loadReviews());
    }
    if (widget.poi.buildingId?.isNotEmpty == true) {
      _promotions = ApiPromotionSource(
        AppDependencies.dioClient.dio,
      ).forPoi(widget.poi.buildingId!, widget.poi.id);
      _events = ApiVisitorEventSource(
        AppDependencies.dioClient.dio,
      ).live(_building, poiId: widget.poi.id);
      pending.add(_settle(_promotions!));
      pending.add(_settle(_events!));
    }
    _initialData = Future.wait(pending);
  }

  // Failed sections retain their existing error/retry UI after preparation.
  Future<void> _settle(Future<Object?> future) async {
    try {
      await future;
    } catch (_) {}
  }

  bool _preparingSheet = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _prepareSheet();
  }

  @override
  void didUpdateWidget(covariant VisitorPoiDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.sheetLoading && !oldWidget.sheetLoading) {
      _contentReady = false;
      _preparingSheet = false;
    }
    _prepareSheet();
  }

  Future<void> _prepareSheet() async {
    if (widget.sheetLoading || _preparingSheet || _contentReady) {
      return;
    }
    _preparingSheet = true;
    await _initialData;
    if (!mounted) return;
    final photos = <String>{
      ..._poi.metadata.images,
      if (widget.imageUrl != null) widget.imageUrl!,
    };
    if (widget.previewPhoto != null) {
      try {
        final photo = await widget.previewPhoto!;
        if (photo != null) photos.add(photo);
      } catch (_) {}
    }
    if (!mounted) return;
    await Future.wait(
      photos.where((photo) => photo.trim().isNotEmpty).map((photo) async {
        try {
          await precacheImage(NetworkImage(photo), context, onError: (_, _) {});
        } catch (_) {
          // A failed image is ready to show its existing placeholder.
        }
      }),
    );
    if (!mounted) return;
    if (widget.sheetLoading) {
      _preparingSheet = false;
      return;
    }
    setState(() => _contentReady = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onSheetReady?.call();
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  void _updateHeader() {
    final collapsed = _scroll.offset > 200;
    if (collapsed != _collapsed) setState(() => _collapsed = collapsed);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Widget _placeMenu({bool hero = false}) => PopupMenuButton<_PoiPlaceAction>(
    tooltip: 'Tùy chọn địa điểm',
    onSelected: _handlePlaceAction,
    itemBuilder: (_) => const [
      PopupMenuItem(
        value: _PoiPlaceAction.report,
        child: Text('Báo cáo sự cố'),
      ),
    ],
    icon: const Icon(Icons.more_horiz_rounded),
    style: IconButton.styleFrom(
      shape: const CircleBorder(),
      backgroundColor: hero
          ? WayFloTokens.bgPrimary.withValues(alpha: .9)
          : null,
      foregroundColor: hero ? WayFloTokens.textPrimary : WayFloTokens.brandBlue,
      minimumSize: const Size(44, 44),
    ),
  );

  Future<void> _loadCurrentAccount() async {
    try {
      final result = await AppDependencies.getProfile.call();
      if (result case Success<UserAccount>(:final data)) {
        if (mounted) setState(() => _currentAccount = data);
      }
    } catch (_) {
      // Reviews remain usable if the profile endpoint is unavailable.
    }
  }

  Future<void> _loadReviews() async {
    final buildingId = widget.poi.buildingId;
    if (buildingId == null || buildingId.isEmpty) return;
    if (_reviewsLoading) return;
    setState(() {
      _reviewsLoading = true;
      _reviewsError = null;
    });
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
      if (mounted) {
        setState(
          () => _reviewsError = 'Chưa tải được đánh giá. Vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _reviewsLoading = false);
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
          placeImageUrl: _poi.metadata.images.isNotEmpty
              ? _poi.metadata.images.first
              : widget.imageUrl,
        ),
      ),
    );
    if (changed == true) await _loadReviews();
  }

  Future<void> _writeReview([int rating = 5]) async {
    final buildingId = widget.poi.buildingId;
    if (buildingId == null || buildingId.isEmpty) return;
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => VisitorReviewComposerPage(
          buildingId: buildingId,
          poiId: widget.poi.id,
          placeName: _poi.name,
          initialRating: rating,
          placeImageUrl: _poi.metadata.images.isNotEmpty
              ? _poi.metadata.images.first
              : widget.imageUrl,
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
            style: FilledButton.styleFrom(
              backgroundColor: WayFloTokens.destructive,
            ),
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
            prepareInitialPoi: true,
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
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => _buildDetail(context, constraints),
  );

  Widget _buildDetail(BuildContext context, BoxConstraints bounds) {
    if (!_contentReady || widget.sheetLoading) {
      final embedded = widget.sheetScrollController != null;
      final skeleton = Material(
        color: embedded ? WayFloTokens.bgPrimary : WayFloTokens.transparent,
        child: SafeArea(
          top: !embedded,
          child: Column(
            children: [
              if (!embedded)
                Align(
                  alignment: Alignment.centerLeft,
                  child: AppBackButton(
                    tooltip: 'Quay lại',
                    onPressed: () => Navigator.maybePop(context),
                  ),
                ),
              Expanded(
                child: ListView(
                  key: const ValueKey('poi-detail-loading'),
                  controller: widget.sheetScrollController,
                  padding: const EdgeInsets.all(WayFloTokens.pageInset),
                  children: const [
                    Center(child: AppSheetHandle()),
                    SizedBox(height: WayFloTokens.space12),
                    WayFloSkeleton(height: 72),
                    SizedBox(height: WayFloTokens.space12),
                    WayFloSkeleton(height: 22),
                    SizedBox(height: WayFloTokens.space12),
                    WayFloSkeleton(height: 22),
                    SizedBox(height: WayFloTokens.space12),
                    WayFloSkeleton(height: WayFloTokens.controlHeight),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
      return embedded
          ? skeleton
          : Stack(
              fit: StackFit.expand,
              children: [const ApprovedEntryBackground(), skeleton],
            );
    }
    final poi = _poi;
    final location = [
      poi.buildingName,
      if (poi.floorName != null) catalogFloorLabel(poi.floorName!),
    ].whereType<String>().where((s) => s.trim().isNotEmpty).join(' · ');
    final images = <String>{
      ...poi.metadata.images
          .map((url) => url.trim())
          .where((url) => url.isNotEmpty),
      if (poi.metadata.images.isEmpty &&
          widget.imageUrl?.trim().isNotEmpty == true)
        widget.imageUrl!.trim(),
    }.toList();
    final canOpen =
        !_detailLoading &&
        _detailError == null &&
        poi.buildingId?.isNotEmpty == true &&
        poi.spaceId?.isNotEmpty == true &&
        poi.placed;
    final embedded = widget.sheetScrollController != null;
    final compact =
        embedded && bounds.maxHeight < MediaQuery.sizeOf(context).height * .75;
    final actions = WayFloButton(
      loading: _opening,
      label: widget.directionsLabel ?? 'Chỉ đường',
      icon: Icons.near_me_outlined,
      shape: RoundedRectangleBorder(borderRadius: WayFloTokens.radiusControl),
      onPressed: widget.onDirections == null
          ? null
          : () {
              widget.onDirections!();
            },
    );
    final pendingDetail = !embedded && _detailLoading;
    final textScaler = MediaQuery.textScalerOf(context);
    final gallery = FutureBuilder<String?>(
      future: widget.previewPhoto,
      builder: (context, preview) {
        final heroImages = images.isNotEmpty
            ? images
            : [
                if (preview.data?.trim().isNotEmpty == true)
                  preview.data!.trim(),
              ];
        return _PoiGallery(
          images: heroImages,
          loading:
              pendingDetail ||
              preview.connectionState == ConnectionState.waiting,
        );
      },
    );
    final content = ListView(
      controller: widget.sheetScrollController ?? _scroll,
      physics: embedded ? const AlwaysScrollableScrollPhysics() : null,
      key: ValueKey(embedded ? 'poi-details-scroll' : 'poi-detail-scroll'),
      padding: EdgeInsets.zero,
      children: [
        if (embedded)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Center(child: AppSheetHandle()),
          ),

        Transform.translate(
          offset: Offset.zero,
          child: Container(
            padding: embedded
                ? const EdgeInsets.fromLTRB(20, 24, 20, 32)
                : const EdgeInsets.fromLTRB(16, 16, 16, 24),
            decoration: BoxDecoration(
              color: WayFloTokens.transparent,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(WayFloTokens.radiusSheetValue),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (embedded)
                  Row(
                    children: [
                      Expanded(
                        child: Text(poi.name, style: WayFloTypography.title1),
                      ),
                      _placeMenu(),
                      IconButton(
                        tooltip: _saved ? 'Bỏ lưu địa điểm' : 'Lưu địa điểm',
                        onPressed: _ready && !_saving ? _save : null,
                        icon: Icon(
                          _saved ? Icons.favorite : Icons.favorite_border,
                          color: WayFloTokens.brandBlue,
                        ),
                      ),
                    ],
                  )
                else
                  Text(poi.name, style: WayFloTypography.title1),
                const SizedBox(height: 10),
                _PoiMetaItem(
                  icon: Icons.location_on_outlined,
                  text: location.isEmpty ? 'Chưa cập nhật vị trí' : location,
                ),
                const SizedBox(height: WayFloTokens.space12),
                if (pendingDetail && poi.openingHours.isEmpty)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: WayFloSkeleton(
                      width: 144,
                      height: textScaler.scale(18),
                    ),
                  )
                else
                  _PoiMetaItem(
                    icon: Icons.schedule_outlined,
                    text: _todayHoursLabel(),
                  ),
                const SizedBox(height: 8),
                if (_reviews.count > 0)
                  PoiDetailRating(
                    rating: _reviews.average,
                    count: _reviews.count,
                  )
                else if (!embedded && _reviewsLoading)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: WayFloSkeleton(
                      width: 128,
                      height: textScaler.scale(18),
                    ),
                  )
                else
                  const _PoiMetaItem(
                    icon: Icons.star_border_rounded,
                    text: 'Chưa có đánh giá',
                  ),
                ...[const SizedBox(height: 20), gallery],
                const Divider(height: 32, color: WayFloTokens.borderSubtle),
                if (embedded && widget.sheetLoading)
                  const LinearProgressIndicator(),
                if (embedded && widget.sheetError != null) ...[
                  Text(widget.sheetError!),
                  TextButton(
                    onPressed: widget.onSheetRetry,
                    child: const Text('Thử lại'),
                  ),
                ] else if (_detailError != null)
                  TextButton(
                    onPressed: _loadDetail,
                    child: Text(_detailError!),
                  ),
                if (pendingDetail && poi.description.trim().isEmpty) ...[
                  const PlaceDetailSectionHeader(title: 'Giới thiệu'),
                  const SizedBox(height: 4),
                  WayFloSkeleton(height: textScaler.scale(18)),
                  const SizedBox(height: 4),
                  FractionallySizedBox(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: .72,
                    child: WayFloSkeleton(height: textScaler.scale(18)),
                  ),
                ] else
                  PlaceDetailExpandableIntro(
                    description: poi.description.trim().isNotEmpty
                        ? poi.description
                        : 'Chưa có mô tả địa điểm.',
                    expanded: _expandedDescription,
                    actionBelow: true,
                    onToggle: () => setState(
                      () => _expandedDescription = !_expandedDescription,
                    ),
                  ),
                if (widget.mapsUrl?.isNotEmpty == true &&
                    widget.onOpenMaps != null)
                  TextButton.icon(
                    onPressed: () => widget.onOpenMaps!(widget.mapsUrl!),
                    icon: const Icon(Icons.open_in_new_rounded),
                    label: const Text('Mở trên Google Maps'),
                  ),
                const Divider(height: 32, color: WayFloTokens.borderSubtle),
                if (poi.buildingId?.isNotEmpty == true) ...[
                  PoiPromotionsSection(
                    buildingId: poi.buildingId!,
                    poiId: poi.id,
                    poiName: poi.name,
                    initialFeed: _promotions,
                  ),
                  PoiEventsSection(
                    initialFeed: _events,
                    building:
                        widget.building ??
                        BuildingModel(
                          id: poi.buildingId!,
                          name: poi.buildingName ?? '',
                          address: '',
                          latitude: null,
                          longitude: null,
                        ),
                    poiId: poi.id,
                  ),
                  const Divider(color: WayFloTokens.selectedFill),
                ],
                if (poi.buildingId?.isNotEmpty == true ||
                    widget.initialReviews != null)
                  BuildingReviewsSection(
                    buildingName: poi.name,
                    reviews: _reviews,
                    myReviewId: _myReviewId,
                    onWriteReview:
                        poi.buildingId?.isNotEmpty == true && !_reviewsLoading
                        ? _myReviewId == null
                              ? () => _writeReview()
                              : _editMyReview
                        : null,
                    onRate:
                        poi.buildingId?.isNotEmpty == true && !_reviewsLoading
                        ? _writeReview
                        : null,
                    poiStyle: !embedded,
                    reviewPromptTitle: 'Đánh giá địa điểm này',
                    hasOwnReview: _myReviewId != null,
                    previewLimit: 5,
                    emptyMessage: _reviewsLoading
                        ? 'Đang tải đánh giá…'
                        : _reviewsError ?? 'Chưa có đánh giá cho địa điểm này.',
                    reviewPromptImageUrl: _currentAccount?.avatarUrl,
                    reviewPromptInitials:
                        _currentAccount?.fullName.trim().isNotEmpty == true
                        ? _currentAccount!.fullName
                              .trim()
                              .split(RegExp(r'\s+'))
                              .map((part) => part[0])
                              .take(2)
                              .join()
                              .toUpperCase()
                        : 'WF',
                    onEditMyReview: _myReviewId == null ? null : _editMyReview,
                    onDeleteMyReview: _myReviewId == null
                        ? null
                        : _deleteMyReview,
                  ),
                if (_reviewsError != null)
                  TextButton(
                    onPressed: _loadReviews,
                    child: const Text('Thử lại đánh giá'),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
    if (embedded) {
      return Material(
        color: WayFloTokens.bgPrimary,
        borderRadius: WayFloTokens.radiusSheet,
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (!compact) const ApprovedEntryBackground(),
            LayoutBuilder(
              builder: (context, constraints) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: compact
                        ? ListView(
                            key: const ValueKey('poi-details-scroll'),
                            controller: widget.sheetScrollController,
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(
                              WayFloTokens.pageInset,
                              WayFloTokens.space12,
                              WayFloTokens.pageInset,
                              0,
                            ),
                            children: [
                              const Center(child: AppSheetHandle()),
                              const SizedBox(height: WayFloTokens.space12),
                              Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: WayFloTokens.radiusCard,
                                    child: SizedBox(
                                      width:
                                          WayFloTokens.space40 +
                                          WayFloTokens.space32,
                                      height:
                                          WayFloTokens.space40 +
                                          WayFloTokens.space32,
                                      child: images.isEmpty
                                          ? const ColoredBox(
                                              color: WayFloTokens.selectedFill,
                                              child: Icon(
                                                Icons.storefront_outlined,
                                                color: WayFloTokens.brandBlue,
                                              ),
                                            )
                                          : Image.network(
                                              images.first,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, _, _) =>
                                                  const ColoredBox(
                                                    color: WayFloTokens
                                                        .selectedFill,
                                                    child: Icon(
                                                      Icons.storefront_outlined,
                                                      color: WayFloTokens
                                                          .brandBlue,
                                                    ),
                                                  ),
                                            ),
                                    ),
                                  ),
                                  const SizedBox(width: WayFloTokens.space12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          poi.name,
                                          style: WayFloTypography.title1,
                                        ),
                                        const SizedBox(
                                          height: WayFloTokens.space4,
                                        ),
                                        Text(
                                          location.isEmpty
                                              ? 'Chưa cập nhật vị trí'
                                              : location,
                                          style: WayFloTypography.body,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: WayFloTokens.space12),
                              Wrap(
                                spacing: WayFloTokens.space12,
                                runSpacing: WayFloTokens.space4,
                                children: [
                                  Text(
                                    _todayHoursLabel(),
                                    style: WayFloTypography.body,
                                  ),
                                  if (_reviews.count > 0)
                                    BuildingRatingSummary(
                                      buildingName: poi.name,
                                      reviews: _reviews,
                                      openOnTap: false,
                                      padding: EdgeInsets.zero,
                                    )
                                  else
                                    const Text(
                                      'Chưa có đánh giá',
                                      style: WayFloTypography.body,
                                    ),
                                ],
                              ),
                              const SizedBox(height: WayFloTokens.space12),
                              SafeArea(
                                top: false,
                                minimum: const EdgeInsets.only(
                                  bottom: WayFloTokens.space12,
                                ),
                                child: actions,
                              ),
                            ],
                          )
                        : content,
                  ),
                  if (!compact && constraints.maxHeight >= 160)
                    SafeArea(
                      top: false,
                      minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      child: actions,
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      // This route needs its own opaque artwork during the push/pop transition.
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ApprovedEntryBackground(),
          Scaffold(
            backgroundColor: WayFloTokens.transparent,
            bottomNavigationBar: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: _PoiActions(
                  loading: _opening,
                  directionsLabel: widget.directionsLabel ?? 'Chỉ đường',
                  onDirections: _opening || !canOpen
                      ? null
                      : () {
                          if (widget.onDirections != null) {
                            widget.onDirections!();
                          } else {
                            _openMap();
                          }
                        },
                  saved: _saved,
                  saving: _saving,
                  onSave: _ready && !_saving ? _save : null,
                  onShare: _sharePlace,
                ),
              ),
            ),
            body: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Padding(
                    key: _collapsed
                        ? const ValueKey('poi-collapsed-header')
                        : null,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        AppBackButton(
                          tooltip: 'Quay lại',
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                        Expanded(
                          child: _collapsed
                              ? Text(
                                  poi.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: WayFloTypography.headline,
                                )
                              : const SizedBox.shrink(),
                        ),
                        _placeMenu(hero: true),
                      ],
                    ),
                  ),
                  Expanded(child: content),
                ],
              ),
            ),
          ),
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
    final now = (widget.clock ?? DateTime.now)();
    final today = detail.hoursTextOn(now);
    final open = detail.isOpenAt(now);
    final status = open == true
        ? 'Đang mở'
        : open == false
        ? 'Đã đóng'
        : 'Hôm nay';
    return today.isEmpty ? 'Chưa cập nhật giờ mở cửa' : '$status · $today';
  }
}

enum _PoiPlaceAction { report, share }

class _PoiGallery extends StatelessWidget {
  const _PoiGallery({required this.images, required this.loading});

  final List<String> images;
  final bool loading;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final imageWidth = images.length > 1
          ? bounds.maxWidth * .78
          : bounds.maxWidth;
      const height = 144.0;
      const skeleton = ColoredBox(
        color: WayFloTokens.bgTint,
        child: WayFloSkeleton(height: height, borderRadius: BorderRadius.zero),
      );
      const fallback = ColoredBox(
        color: WayFloTokens.selectedFill,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.storefront_outlined,
                size: 32,
                color: WayFloTokens.brandBlue,
              ),
              SizedBox(height: 4),
              Text('Chưa có ảnh', style: WayFloTypography.caption),
            ],
          ),
        ),
      );
      return SizedBox(
        height: height,
        child: ListView.separated(
          key: const ValueKey('poi-photo-strip'),
          primary: false,
          scrollDirection: Axis.horizontal,
          itemCount: images.isEmpty ? 1 : images.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (context, index) => SizedBox(
            width: imageWidth,
            child: ClipRRect(
              borderRadius: WayFloTokens.radiusCard,
              child: images.isEmpty
                  ? (loading ? skeleton : fallback)
                  : Image.network(
                      images[index],
                      fit: BoxFit.cover,
                      frameBuilder: (_, child, frame, synchronous) =>
                          synchronous || frame != null ? child : skeleton,
                      errorBuilder: (_, _, _) => fallback,
                    ),
            ),
          ),
        ),
      );
    },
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
      Icon(
        icon,
        size: 20,
        color:
            icon == Icons.location_on_outlined ||
                icon == Icons.schedule_outlined
            ? WayFloTokens.brandBlue
            : WayFloTokens.textSecondary,
      ),
      const SizedBox(width: 9),
      Expanded(
        child: Text(
          text,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: WayFloTypography.subheadline,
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
      final directions = WayFloButton(
        onPressed: onDirections,
        icon: Icons.near_me_outlined,
        label: directionsLabel,
        loading: loading,
        shape: RoundedRectangleBorder(borderRadius: WayFloTokens.radiusControl),
      );
      Widget secondaryAction({
        required String tooltip,
        required String label,
        required Widget icon,
        required VoidCallback? onPressed,
      }) => Tooltip(
        message: tooltip,
        child: TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            foregroundColor: WayFloTokens.brandBlue,
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              icon,
              const SizedBox(height: 4),
              Text(
                label,
                style: WayFloTypography.caption.copyWith(
                  color: WayFloTokens.textPrimary,
                ),
              ),
            ],
          ),
        ),
      );
      final save = secondaryAction(
        tooltip: saved ? 'Bỏ lưu địa điểm' : 'Lưu địa điểm',
        label: saved ? 'Đã lưu' : 'Lưu',
        onPressed: onSave,
        icon: saving
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(
                saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              ),
      );
      final share = secondaryAction(
        tooltip: 'Chia sẻ địa điểm',
        label: 'Chia sẻ',
        onPressed: onShare,
        icon: const Icon(Icons.ios_share_outlined),
      );
      if (bounds.maxWidth < 250 || largeText) {
        return Column(
          mainAxisSize: MainAxisSize.min,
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
          save,
          const SizedBox(width: 8),
          share,
        ],
      );
    },
  );
}
