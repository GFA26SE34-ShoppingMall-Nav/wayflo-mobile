import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'dart:async';
import 'map_building_preview.dart';
import '../../data/models/building_review.dart';
import 'building_photo_gallery.dart';
import 'building_reviews_section.dart';
import 'building_events_section.dart';
import 'building_featured_pois.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_event_source.dart';

import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/continuous_page_background.dart';
import 'package:wayflo_mobile/core/widgets/map_flow_ui.dart';
import 'package:wayflo_mobile/features/search/presentation/search_discovery_ui.dart';
import 'package:wayflo_mobile/core/widgets/reference_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/features/favorites/data/favorites_source.dart';
import 'package:wayflo_mobile/features/promotions/presentation/building_promotions_section.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_poi_list_page.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_source.dart';
import 'package:wayflo_mobile/features/reviews/data/review_source.dart';
import 'package:wayflo_mobile/features/reviews/presentation/visitor_review_pages.dart';

/// Standalone details route; the map remains mounted underneath it.
class BuildingDetailsPage extends StatelessWidget {
  const BuildingDetailsPage({
    super.key,
    required this.building,
    this.distanceMeters,
    this.onStartDirections,
    this.favorites,
    this.recommendationSource,
    this.backLabel = 'Quay lại',
    this.reviews,
    this.reviewSource,
    this.eventSource,
  });
  final BuildingModel building;
  final double? distanceMeters;
  final VoidCallback? onStartDirections;
  final FavoritesSource? favorites;
  final RecommendationSource? recommendationSource;
  final String backLabel;
  final BuildingReviewCollection? reviews;
  final ReviewSource? reviewSource;
  final VisitorEventSource? eventSource;

  @override
  Widget build(BuildContext context) => MapExperienceTheme(
    child: ContinuousPageScaffold(
      backgroundColor: Colors.white,
      appBar: MapFlowAppBar(
        title: 'Chi tiết tòa nhà',
        height: MapFlowAppBar.heightFor(context),
        backLabel: backLabel,
        onBack: () => Navigator.of(context).maybePop(),
      ),
      body: SearchDiscoveryBackground(
        child: SafeArea(
          top: false,
          child: BuildingDetailsSheet(
            building: building,
            distanceMeters: distanceMeters,
            onStartDirections: onStartDirections,
            favorites: favorites,
            recommendationSource: recommendationSource,
            fullPage: true,
            reviews: reviews,
            reviewSource: reviewSource,
            eventSource: eventSource,
            onClose: () => Navigator.of(context).pop(),
          ),
        ),
      ),
    ),
  );
}

/// Uses normal scrolling for a page and draggable scrolling for map previews.
class _DetailsViewport extends StatefulWidget {
  const _DetailsViewport({
    required this.fullPage,
    required this.controller,
    required this.initialChildSize,
    required this.minChildSize,
    required this.maxChildSize,
    required this.snap,
    required this.snapSizes,
    required this.shouldCloseOnMinExtent,
    required this.builder,
  });
  final bool fullPage, snap, shouldCloseOnMinExtent;
  final double initialChildSize, minChildSize, maxChildSize;
  final List<double> snapSizes;
  final DraggableScrollableController controller;
  final ScrollableWidgetBuilder builder;
  @override
  State<_DetailsViewport> createState() => _DetailsViewportState();
}

class _DetailsViewportState extends State<_DetailsViewport> {
  final _scroll = ScrollController();
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.fullPage
      ? widget.builder(context, _scroll)
      : DraggableScrollableSheet(
          controller: widget.controller,
          initialChildSize: widget.initialChildSize,
          minChildSize: widget.minChildSize,
          maxChildSize: widget.maxChildSize,
          snap: widget.snap,
          snapSizes: widget.snapSizes,
          shouldCloseOnMinExtent: widget.shouldCloseOnMinExtent,
          builder: widget.builder,
        );
}

/// Allows the owning route to collapse details before leaving the map preview.
class BuildingDetailsSheetController {
  Future<bool> Function()? _collapse;

  Future<bool> collapseDetails() async => await _collapse?.call() ?? false;
}

/// A persistent map sheet: drag its content to expand, then scroll the details.
class BuildingDetailsSheet extends StatefulWidget {
  const BuildingDetailsSheet({
    super.key,
    required this.building,
    required this.onClose,
    this.distanceMeters,
    this.onStartDirections,
    this.isRouting = false,
    this.bottomInset = 0,
    this.initiallyExpanded = false,
    this.favorites,
    this.recommendationSource,
    this.fullPage = false,
    this.navigationController,
    this.dismissible = true,
    this.reviews,
    this.reviewSource,
    this.eventSource,
  });

  final BuildingModel building;
  final BuildingReviewCollection? reviews;
  final ReviewSource? reviewSource;
  final VisitorEventSource? eventSource;
  final bool fullPage;
  final BuildingDetailsSheetController? navigationController;
  final bool dismissible;
  final VoidCallback onClose;
  final double? distanceMeters;
  final VoidCallback? onStartDirections;
  final bool isRouting;
  final double bottomInset;
  final bool initiallyExpanded;
  final RecommendationSource? recommendationSource;

  /// Where the heart is kept; the visitor's account unless a test gives another.
  final FavoritesSource? favorites;

  @override
  State<BuildingDetailsSheet> createState() => _BuildingDetailsSheetState();
}

class _BuildingDetailsSheetState extends State<BuildingDetailsSheet> {
  static const _blue = WfDashColors.primary;
  final _controller = DraggableScrollableController();
  bool _saved = false;
  bool _saving = false;
  bool _savedReady = false;
  bool _closing = false;
  int _photoIndex = 0;
  late BuildingReviewCollection _reviews =
      widget.reviews ??
      const BuildingReviewCollection(items: [], isMock: false);
  bool _reviewsLoading = false;
  String? _reviewsError;

  void _handleClose() {
    if (_closing) return;
    _closing = true;
    widget.onClose();
  }

  @override
  void initState() {
    super.initState();
    unawaited(_readSaved());
    if (widget.reviews == null) unawaited(_loadReviews());
  }

  @override
  void dispose() {
    widget.navigationController?._collapse = null;
    _controller.dispose();
    super.dispose();
  }

  FavoritesSource get _favorites =>
      widget.favorites ?? AppDependencies.favorites;

  Future<void> _loadReviews() async {
    if (_reviewsLoading) return;
    setState(() {
      _reviewsLoading = true;
      _reviewsError = null;
    });
    try {
      final reviews = await (widget.reviewSource ?? AppDependencies.reviews)
          .buildingReviews(widget.building.id);
      if (mounted) {
        setState(() {
          _reviews = reviews;
          _reviewsError = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _reviewsError = 'Không thể tải đánh giá tòa nhà. Vui lòng thử lại.';
        });
      }
    } finally {
      if (mounted) setState(() => _reviewsLoading = false);
    }
  }

  Future<void> _writeBuildingReview() async {
    if (_reviewsLoading) return;
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => VisitorReviewComposerPage(
          buildingId: widget.building.id,
          placeName: widget.building.name,
          placeImageUrl: widget.building.images.isEmpty
              ? null
              : widget.building.images.first,
          initialRating: _reviews.myReview?.stars ?? 5,
          source: widget.reviewSource,
        ),
      ),
    );
    if (changed == true && mounted) await _loadReviews();
  }

  Future<void> _readSaved() async {
    try {
      final ids = await _favorites.ids();
      if (!mounted) return;
      setState(() {
        _saved = ids.buildingIds.contains(widget.building.id);
        _savedReady = true;
      });
    } catch (_) {
      if (mounted) _error('Không thể đọc danh sách đã lưu.');
    }
  }

  Future<void> _toggleSaved() async {
    if (_saving || !_savedReady) return;
    setState(() => _saving = true);
    try {
      final next = !_saved;
      await _favorites.setBuilding(widget.building.id, next);
      if (mounted) setState(() => _saved = next);
    } catch (_) {
      if (mounted) _error('Không thể lưu tòa nhà. Vui lòng thử lại.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _error(String message) => AppTopNotification.showError(context, message);

  Uri? get _directions {
    final building = widget.building;
    if (!building.hasCoordinates) return null;
    return Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '${building.latitude},${building.longitude}',
    });
  }

  Uri? get _website {
    final value = widget.building.website?.trim();
    if (value == null || value.isEmpty) return null;
    final uri = Uri.tryParse(value.contains('://') ? value : 'https://$value');
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty) {
      return null;
    }
    return uri;
  }

  Future<void> _open(Uri uri) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // A device may not have an app that handles this URI.
    }
    if (mounted) _error('Không mở được ứng dụng. Vui lòng thử lại.');
  }

  String get _hours {
    String short(String value) =>
        value.length >= 5 ? value.substring(0, 5) : value;
    final building = widget.building;
    if (building.openingTime == null || building.closingTime == null) {
      return 'Chưa cập nhật giờ mở cửa';
    }
    return '${short(building.openingTime!)} – ${short(building.closingTime!)}';
  }

  String? get _distance {
    final meters = widget.distanceMeters;
    if (meters == null) return null;
    return meters < 1000
        ? '${meters.round()} m'
        : '${(meters / 1000).toStringAsFixed(1)} km';
  }

  String get _address => widget.building.address.isNotEmpty
      ? widget.building.address
      : 'Chưa cập nhật địa chỉ';

  Future<void> _setSheetExtent(ScrollController scroll, double target) async {
    if (scroll.hasClients) {
      await scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
      );
    }
    if (!mounted || !_controller.isAttached) return;
    await _controller.animateTo(
      target,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _showPhotos() {
    if (widget.building.images.isEmpty) return;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: 'Đóng ảnh',
                  onPressed: () => Navigator.pop(dialogContext),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
              _photos(),
            ],
          ),
        ),
      ),
    );
  }

  void _openMap() => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => Building3DPage(building: widget.building),
    ),
  );

  void _openShops() => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => BuildingPoiListPage(
        building: widget.building,
        recommendationSource: widget.recommendationSource,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (widget.fullPage) return _fullPage(context);
    final building = widget.building;
    return LayoutBuilder(
      builder: (context, box) {
        final resting =
            ((buildingPreviewRestingHeight(context) + widget.bottomInset) /
                    box.maxHeight)
                .clamp(.2, .88)
                .toDouble();
        final expandedSize = (resting + .08).clamp(.78, .96).toDouble();
        return NotificationListener<DraggableScrollableNotification>(
          onNotification: (n) {
            if (widget.dismissible && n.extent <= .02) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _handleClose();
              });
            }
            return false;
          },
          child: _DetailsViewport(
            fullPage: widget.fullPage,
            controller: _controller,
            initialChildSize: widget.initiallyExpanded ? expandedSize : resting,
            minChildSize: widget.dismissible ? 0 : resting,
            maxChildSize: 1,
            snap: true,
            snapSizes: [resting, expandedSize],
            shouldCloseOnMinExtent: false,
            builder: (context, scroll) {
              widget.navigationController?._collapse = () async {
                if (!_controller.isAttached ||
                    _controller.size <= resting + .06) {
                  return false;
                }
                await _setSheetExtent(scroll, resting);
                return true;
              };
              return MapExperienceTheme(
                child: Material(
                  color: Colors.white,
                  elevation: 4,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListenableBuilder(
                    listenable: _controller,
                    builder: (context, _) {
                      final expanded =
                          widget.fullPage ||
                          (_controller.isAttached
                              ? _controller.size > resting + .06
                              : widget.initiallyExpanded);
                      final summary = MapBuildingPreview(
                        name: building.name,
                        address: _address,
                        hours: _hours,
                        distance: _distance,
                        imageUrl:
                            building.images.firstOrNull ?? building.logoUrl,
                        on3d: _openMap,
                        onDirections:
                            widget.onStartDirections ??
                            (_directions == null
                                ? null
                                : () => _open(_directions!)),
                        routing: widget.isRouting,
                        saved: _saved,
                        onSaved: _savedReady && !_saving ? _toggleSaved : null,
                        onDetails: () => _setSheetExtent(
                          scroll,
                          expanded ? resting : expandedSize,
                        ),
                        expanded: expanded,
                        onClose: widget.dismissible ? _handleClose : null,
                        onPhotos: building.images.isEmpty ? null : _showPhotos,
                      );
                      return Column(
                        children: [
                          _SheetHandle(
                            onExpand: () => _setSheetExtent(
                              scroll,
                              expanded ? resting : expandedSize,
                            ),
                            onDrag: (details) {
                              if (!_controller.isAttached) return;
                              _controller.jumpTo(
                                (_controller.size -
                                        details.delta.dy / box.maxHeight)
                                    .clamp(
                                      widget.dismissible ? 0.0 : resting,
                                      1.0,
                                    ),
                              );
                            },
                            onDragEnd: () {
                              if (!_controller.isAttached) return;
                              final size = _controller.size;
                              final target =
                                  widget.dismissible && size < resting / 2
                                  ? 0.0
                                  : size < (resting + expandedSize) / 2
                                  ? resting
                                  : expandedSize;
                              _setSheetExtent(scroll, target);
                            },
                          ),
                          Expanded(
                            child: CustomScrollView(
                              key: const ValueKey('building-details-scroll'),
                              controller: scroll,
                              slivers: [
                                SliverPadding(
                                  padding: EdgeInsets.fromLTRB(
                                    16,
                                    0,
                                    16,
                                    expanded ? 0 : 16 + widget.bottomInset,
                                  ),
                                  sliver: SliverToBoxAdapter(child: summary),
                                ),
                                if (expanded)
                                  SliverPadding(
                                    padding: EdgeInsets.fromLTRB(
                                      16,
                                      0,
                                      16,
                                      28 + widget.bottomInset,
                                    ),
                                    sliver: SliverList.list(
                                      children: [
                                        const Divider(height: 34),
                                        const Text(
                                          'Giới thiệu',
                                          style: WfDashType.cardTitle,
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          building.description
                                                      ?.trim()
                                                      .isNotEmpty ==
                                                  true
                                              ? building.description!
                                              : 'Tòa nhà chưa cập nhật giới thiệu.',
                                          style: const MapText.body(
                                            color: WfDashColors.textSecondary,
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 20,
                                            bottom: 12,
                                          ),
                                          child: Wrap(
                                            spacing: 12,
                                            runSpacing: 4,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              const Text(
                                                'Cửa hàng & tiện ích',
                                                style: MapText.cardTitle(),
                                              ),
                                              TextButton(
                                                onPressed: _openShops,
                                                child: const Text(
                                                  'Xem tất cả ›',
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        ReferenceSurface(
                                          onTap: _openShops,
                                          child: Padding(
                                            padding: const EdgeInsets.all(16),
                                            child: Row(
                                              children: [
                                                const Icon(
                                                  Icons.storefront_outlined,
                                                  color: _blue,
                                                ),
                                                const SizedBox(width: 12),
                                                const Expanded(
                                                  child: Text(
                                                    'Khám phá cửa hàng và tiện ích',
                                                    style: MapText.body(),
                                                  ),
                                                ),
                                                const Icon(
                                                  Icons.chevron_right_rounded,
                                                  color: _blue,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const Divider(height: 32),
                                        const Text(
                                          'Thông tin liên hệ',
                                          style: WfDashType.cardTitle,
                                        ),
                                        _contact(
                                          Icons.call_outlined,
                                          building.hotline?.trim().isNotEmpty ==
                                                  true
                                              ? building.hotline!.trim()
                                              : 'Chưa cập nhật hotline',
                                          building.hotline?.trim().isNotEmpty ==
                                                  true
                                              ? () => _open(
                                                  Uri(
                                                    scheme: 'tel',
                                                    path: building.hotline,
                                                  ),
                                                )
                                              : null,
                                        ),
                                        _contact(
                                          Icons.language_rounded,
                                          _website?.host ??
                                              'Chưa cập nhật website',
                                          _website == null
                                              ? null
                                              : () => _open(_website!),
                                        ),
                                        _contact(
                                          Icons.location_on_outlined,
                                          building.address.isEmpty
                                              ? 'Chưa cập nhật địa chỉ'
                                              : building.address,
                                          _directions == null
                                              ? null
                                              : () => _open(_directions!),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  bool _descriptionExpanded = false;

  Widget _fullPage(BuildContext context) {
    final building = widget.building;
    final description = building.description?.trim();
    final hotline = building.hotline?.trim();
    return Column(
      children: [
        Expanded(
          child: ListView(
            key: const ValueKey('building-details-scroll'),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              BuildingPhotoGallery(
                key: ValueKey('building-gallery:${building.id}'),
                photos: building.images.isEmpty
                    ? buildingPreviewPhotos
                    : [for (final url in building.images) BuildingPhoto(url)],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          building.name,
                          style: const MapLabelStyle.buildingTitle(),
                        ),
                        const SizedBox(height: 6),
                        BuildingRatingSummary(
                          buildingName: building.name,
                          reviews: _reviews,
                          padding: const EdgeInsets.symmetric(vertical: 4),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: _saved ? 'Bỏ lưu tòa nhà' : 'Lưu tòa nhà',
                    onPressed: _savedReady && !_saving ? _toggleSaved : null,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: Icon(
                      _saved
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: _saved ? _blue : WfDashColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 20,
                    color: WfDashColors.textSecondary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _address,
                      style: const MapText.body(
                        color: WfDashColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _buildingInfoStrip(context),
              if (description != null && description.isNotEmpty) ...[
                const Divider(height: 32),
                _pageHeading('Giới thiệu'),
                const SizedBox(height: 10),
                _pageDescription(description),
              ],
              const SizedBox(height: 20),
              const Divider(height: 1),
              BuildingPromotionsSection(
                buildingId: building.id,
                buildingName: building.name,
              ),
              BuildingFeaturedPois(
                building: building,
                onViewAll: _openShops,
                source: widget.recommendationSource,
              ),
              const Divider(height: 1),
              const SizedBox(height: 16),
              BuildingEventsSection(
                building: building,
                source: widget.eventSource,
              ),
              BuildingReviewsSection(
                key: const ValueKey('building-reviews-section'),
                buildingName: building.name,
                reviews: _reviews,
                myReviewId: _reviews.myReview?.id,
                onWriteReview: _reviewsLoading ? null : _writeBuildingReview,
                hasOwnReview: _reviews.myReview != null,
              ),
              if (_reviewsLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Đang tải đánh giá…'),
                ),
              if (_reviewsError != null) ...[
                Text(
                  _reviewsError!,
                  style: const TextStyle(color: Color(0xFF53627C)),
                ),
                TextButton(
                  onPressed: _loadReviews,
                  child: const Text('Thử lại'),
                ),
              ],
              if ((hotline != null && hotline.isNotEmpty) ||
                  _website != null) ...[
                const SizedBox(height: 24),
                _pageHeading('Liên hệ'),
                const SizedBox(height: 8),
                if (hotline != null && hotline.isNotEmpty)
                  _pageContact(
                    Icons.call_outlined,
                    hotline,
                    () => _open(Uri(scheme: 'tel', path: hotline)),
                  ),
                if (_website != null)
                  _pageContact(
                    Icons.language_outlined,
                    _website!.host,
                    () => _open(_website!),
                  ),
              ],
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: ContinuousPageBackground.active(context)
                ? Colors.transparent
                : Colors.white,
            border: ContinuousPageBackground.active(context)
                ? null
                : const Border(top: BorderSide(color: WfDashColors.cardBorder)),
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: BuildingPrimaryActions(
            onExplore: _openMap,
            onDirections:
                widget.onStartDirections ??
                (_directions == null ? null : () => _open(_directions!)),
          ),
        ),
      ],
    );
  }

  Widget _pageDescription(String description) => LayoutBuilder(
    builder: (context, box) {
      const style = MapText.body(color: WfDashColors.textSecondary);
      final painter = TextPainter(
        text: TextSpan(text: description, style: style),
        maxLines: 3,
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout(maxWidth: box.maxWidth);
      final hasMore = painter.didExceedMaxLines;
      painter.dispose();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            description,
            style: style,
            maxLines: _descriptionExpanded ? null : 3,
            overflow: _descriptionExpanded ? null : TextOverflow.ellipsis,
          ),
          if (hasMore)
            TextButton(
              onPressed: () =>
                  setState(() => _descriptionExpanded = !_descriptionExpanded),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(48, 48),
                alignment: Alignment.centerLeft,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_descriptionExpanded ? 'Thu gọn' : 'Xem thêm'),
                  const SizedBox(width: 4),
                  Icon(
                    _descriptionExpanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 18,
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );

  Widget _pageHeading(String text) =>
      Text(text, style: const MapText.cardTitle(color: WfDashColors.text));

  Widget _buildingInfoStrip(BuildContext context) => Container(
    key: const ValueKey('building-info-strip'),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .65),
      borderRadius: BorderRadius.circular(12),
    ),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final hours = _pageMeta(Icons.schedule_outlined, _hours);
        if (_distance == null) return hours;
        final distance = _pageMeta(Icons.near_me_outlined, _distance!);
        if (constraints.maxWidth < 290 ||
            MediaQuery.textScalerOf(context).scale(14) > 18) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [hours, const SizedBox(height: 12), distance],
          );
        }
        return Row(
          children: [
            Expanded(child: hours),
            Container(
              width: 1,
              height: 22,
              margin: const EdgeInsets.symmetric(horizontal: 14),
              color: const Color(0xFFD5E2F6),
            ),
            Expanded(child: distance),
          ],
        );
      },
    ),
  );

  Widget _pageMeta(IconData icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: WfDashColors.textSecondary),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          text,
          style: const MapText.body(color: WfDashColors.textSecondary),
        ),
      ),
    ],
  );

  Widget _pageContact(IconData icon, String label, VoidCallback onTap) =>
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, size: 20, color: WfDashColors.textSecondary),
        title: Text(label, style: const MapText.body(color: WfDashColors.text)),
        trailing: const Icon(
          Icons.north_east_rounded,
          size: 16,
          color: WfDashColors.textSecondary,
        ),
        onTap: onTap,
      );

  Widget _contact(IconData icon, String text, VoidCallback? onTap) => Column(
    children: [
      ListTile(
        contentPadding: EdgeInsets.zero,
        onTap: onTap,
        leading: Icon(icon, color: _blue),
        title: Text(
          text,
          style: const MapText.body(color: WfDashColors.textSecondary),
        ),
        trailing: onTap == null
            ? null
            : const Icon(Icons.chevron_right_rounded, size: 20),
      ),
      const Divider(height: 1),
    ],
  );

  Widget _photos() {
    final images = widget.building.images;
    final fallback = Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [WfDashColors.tint100, WfDashColors.tint50],
        ),
      ),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.apartment_rounded,
              color: WfDashColors.tint300,
              size: 64,
            ),
            SizedBox(height: 10),
            Text(
              'Chưa có ảnh tòa nhà',
              style: MapText.caption(color: WfDashColors.textSecondary),
            ),
          ],
        ),
      ),
    );
    return ClipRRect(
      borderRadius: MapGeometry.control,
      child: SizedBox(
        height: ((MediaQuery.sizeOf(context).width - 40) * .625).clamp(
          160,
          280,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (images.isEmpty)
              fallback
            else
              PageView.builder(
                itemCount: images.length,
                onPageChanged: (value) => setState(() => _photoIndex = value),
                itemBuilder: (context, index) => Image.network(
                  images[index],
                  fit: BoxFit.cover,
                  errorBuilder: (_, error, stack) => fallback,
                ),
              ),
            if (images.isNotEmpty)
              Positioned(
                right: 12,
                bottom: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: MapGeometry.control,
                  ),
                  child: Text(
                    '${_photoIndex + 1}/${images.length} ảnh',
                    style: const MapText.caption(color: Colors.white),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle({
    required this.onExpand,
    required this.onDrag,
    required this.onDragEnd,
  });
  final VoidCallback onExpand, onDragEnd;
  final ValueChanged<DragUpdateDetails> onDrag;
  @override
  Widget build(BuildContext context) => GestureDetector(
    onVerticalDragUpdate: onDrag,
    onVerticalDragEnd: (_) => onDragEnd(),
    child: SizedBox(
      height: 40,
      child: Semantics(
        label: 'Mở rộng hoặc thu gọn chi tiết tòa nhà',
        button: true,
        child: Material(
          color: Colors.white,
          child: InkWell(
            onTap: onExpand,
            child: Center(
              child: Container(
                width: 32,
                height: 4,
                decoration: BoxDecoration(
                  color: WfDashColors.cardBorder,
                  borderRadius: MapGeometry.control,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
