import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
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
  UserAccount? _currentAccount;
  VisitorPoi get _poi => _detail ?? widget.poi;
  @override
  void initState() {
    super.initState();
    if (widget.initialReviews != null) _reviews = widget.initialReviews!;
    _readSaved();
    _loadCurrentAccount();
    if (widget.detailLoader != null ||
        widget.poi.buildingId?.isNotEmpty == true) {
      _loadDetail();
    }
    if (widget.initialReviews == null) _loadReviews();
  }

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
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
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
        body: ListView(
          key: const ValueKey('poi-detail-scroll'),
          padding: EdgeInsets.zero,
          children: [
            _PoiHero(
              images: images,
              onBack: () => Navigator.of(context).maybePop(),
              onSave: _ready && !_saving ? _save : null,
              saved: _saved,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    poi.name,
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF17245C),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_reviews.count > 0 || poi.metadata.rating != null)
                    PoiDetailRating(
                      rating: _reviews.count > 0
                          ? _reviews.average
                          : poi.metadata.rating,
                      count: _reviews.count > 0
                          ? _reviews.count
                          : poi.metadata.reviewCount,
                    )
                  else
                    const Text(
                      'Chưa có đánh giá',
                      style: TextStyle(color: Color(0xFF64708C)),
                    ),
                  const SizedBox(height: 22),
                  PlaceDetailExpandableIntro(
                    description: poi.description.isNotEmpty
                        ? poi.description
                        : preview.description,
                    expanded: _expandedDescription,
                    onToggle: () => setState(
                      () => _expandedDescription = !_expandedDescription,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Divider(color: Color(0xFFD9E2F6)),
                  _PoiMetaItem(
                    icon: Icons.location_on_outlined,
                    text: location.isEmpty ? 'Chưa cập nhật vị trí' : location,
                  ),
                  const Divider(color: Color(0xFFD9E2F6)),
                  _PoiMetaItem(
                    icon: Icons.schedule_outlined,
                    text: _todayHoursLabel(),
                  ),
                  const Divider(color: Color(0xFFD9E2F6)),
                  const SizedBox(height: 18),
                  if (poi.openingHours.isNotEmpty) _hoursDisclosure(),
                  Align(
                    alignment: Alignment.centerRight,
                    child: PopupMenuButton<_PoiPlaceAction>(
                      tooltip: 'Tùy chọn địa điểm',
                      onSelected: _handlePlaceAction,
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: _PoiPlaceAction.report,
                          child: Text('Báo cáo sự cố'),
                        ),
                      ],
                      icon: const Icon(Icons.more_horiz_rounded, size: 20),
                    ),
                  ),
                  if (poi.buildingId?.isNotEmpty == true) ...[
                    const SizedBox(height: 36),
                    const Divider(color: Color(0xFFD9E2F6)),
                    PoiPromotionsSection(
                      buildingId: poi.buildingId!,
                      poiId: poi.id,
                      poiName: poi.name,
                    ),
                    if (widget.building != null)
                      PoiEventsSection(
                        building: widget.building!,
                        poiId: poi.id,
                      ),
                    const Divider(color: Color(0xFFD9E2F6)),
                    BuildingReviewsSection(
                      buildingName: poi.name,
                      reviews: _reviews,
                      externalRating: poi.metadata.rating,
                      externalReviewCount: poi.metadata.reviewCount,
                      myReviewId: _myReviewId,
                      onRate: _writeReview,
                      reviewPromptTitle: 'Đánh giá địa điểm này',
                      reviewPromptImageUrl: _currentAccount?.avatarUrl,
                      reviewPromptInitials:
                          _currentAccount?.fullName.isNotEmpty == true
                          ? _currentAccount!.fullName
                                .substring(0, 1)
                                .toUpperCase()
                          : 'WF',
                      onEditMyReview: _myReviewId == null
                          ? null
                          : _editMyReview,
                      onDeleteMyReview: _myReviewId == null
                          ? null
                          : _deleteMyReview,
                    ),
                  ],
                  if (poi.buildingId?.isNotEmpty != true &&
                      widget.initialReviews != null)
                    BuildingReviewsSection(
                      buildingName: poi.name,
                      reviews: _reviews,
                    ),
                ],
              ),
            ),
          ],
        ),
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

class _PoiHero extends StatefulWidget {
  const _PoiHero({
    required this.images,
    required this.onBack,
    required this.onSave,
    required this.saved,
  });
  final List<String> images;
  final VoidCallback onBack;
  final VoidCallback? onSave;
  final bool saved;
  @override
  State<_PoiHero> createState() => _PoiHeroState();
}

class _PoiHeroState extends State<_PoiHero> {
  int _index = 0;
  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return SizedBox(
      height: top + 254,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (widget.images.isEmpty)
            const ColoredBox(
              color: Color(0xFFDFE9F6),
              child: Center(
                child: Icon(
                  Icons.storefront_outlined,
                  size: 64,
                  color: Color(0xFF7C9DC8),
                ),
              ),
            )
          else
            PageView.builder(
              itemCount: widget.images.length,
              onPageChanged: (value) => setState(() => _index = value),
              itemBuilder: (context, index) => Image.network(
                widget.images[index],
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const ColoredBox(
                  color: Color(0xFFDFE9F6),
                  child: Center(
                    child: Icon(Icons.storefront_outlined, size: 64),
                  ),
                ),
              ),
            ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x55000000),
                  Colors.transparent,
                  Color(0x44000000),
                ],
              ),
            ),
          ),
          Positioned(
            top: top + 12,
            left: 18,
            child: _HeroAction(
              icon: Icons.arrow_back_ios_new_rounded,
              onTap: widget.onBack,
              tooltip: 'Quay lại',
            ),
          ),
          Positioned(
            top: top + 12,
            right: 18,
            child: _HeroAction(
              icon: widget.saved
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              onTap: widget.onSave,
              tooltip: 'Lưu địa điểm',
            ),
          ),
          if (widget.images.length > 1)
            Positioned(
              bottom: 12,
              left: 0,
              right: 0,
              child: Row(
                key: const ValueKey('poi-hero-dots'),
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < widget.images.length && i < 6; i++)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: i == _index ? Colors.white : Colors.white54,
                        shape: BoxShape.circle,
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

class _HeroAction extends StatelessWidget {
  const _HeroAction({
    required this.icon,
    required this.onTap,
    required this.tooltip,
  });
  final IconData icon;
  final VoidCallback? onTap;
  final String tooltip;
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onTap,
    icon: Icon(icon, color: Colors.white, size: 22),
    style: IconButton.styleFrom(
      backgroundColor: const Color(0x880D223A),
      minimumSize: const Size(44, 44),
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
          Expanded(child: save),
          const SizedBox(width: 8),
          share,
        ],
      );
    },
  );
}
