import 'building_opening_status.dart';
import 'building_share.dart';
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

/// Standalone, full-screen building details route.
class BuildingDetailsPage extends StatelessWidget {
  const BuildingDetailsPage({
    super.key,
    required this.building,
    this.distanceMeters,
    this.onStartDirections,
    this.onStartNavigation,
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
  final VoidCallback? onStartNavigation;
  final FavoritesSource? favorites;
  final RecommendationSource? recommendationSource;
  final String backLabel;
  final BuildingReviewCollection? reviews;
  final ReviewSource? reviewSource;
  final VisitorEventSource? eventSource;

  @override
  Widget build(BuildContext context) => MapExperienceTheme(
    child: Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF10213E),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          tooltip: backLabel,
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text(
          'Chi tiết tòa nhà',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
      body: BuildingDetailsSheet(
        building: building,
        distanceMeters: distanceMeters,
        onStartDirections: onStartDirections,
        onStartNavigation: onStartNavigation,
        favorites: favorites,
        recommendationSource: recommendationSource,
        fullPage: true,
        reviews: reviews,
        reviewSource: reviewSource,
        eventSource: eventSource,
        onClose: () => Navigator.of(context).pop(),
      ),
    ),
  );
}

class _BuildingDetailsPageSkeleton extends StatefulWidget {
  const _BuildingDetailsPageSkeleton();

  @override
  State<_BuildingDetailsPageSkeleton> createState() =>
      _BuildingDetailsPageSkeletonState();
}

class _BuildingDetailsPageSkeletonState
    extends State<_BuildingDetailsPageSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.white,
    child: AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) {
        final color = Color.lerp(
          const Color(0xFFE9EEF6),
          const Color(0xFFF5F7FB),
          _pulse.value,
        )!;
        Widget block({
          double? width,
          required double height,
          double radius = 10,
        }) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(radius),
          ),
        );

        return ListView(
          key: const ValueKey('building-details-page-skeleton'),
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            AspectRatio(
              aspectRatio: 1.9,
              child: block(height: 190, radius: 14),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(child: block(height: 25)),
                const SizedBox(width: 52),
                block(width: 44, height: 44, radius: 22),
              ],
            ),
            const SizedBox(height: 10),
            block(width: 190, height: 16, radius: 8),
            const SizedBox(height: 24),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                block(width: 20, height: 20, radius: 10),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      block(height: 15, radius: 7),
                      const SizedBox(height: 8),
                      block(width: 245, height: 15, radius: 7),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            block(height: 76, radius: 14),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: block(height: 48, radius: 14)),
                const SizedBox(width: 10),
                Expanded(child: block(height: 48, radius: 14)),
                const SizedBox(width: 8),
                block(width: 48, height: 48, radius: 24),
              ],
            ),
            const SizedBox(height: 26),
            Row(
              children: [
                Expanded(child: block(height: 20, radius: 8)),
                const SizedBox(width: 76),
                block(width: 74, height: 16, radius: 8),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: block(height: 190, radius: 12)),
                const SizedBox(width: 12),
                Expanded(child: block(height: 190, radius: 12)),
              ],
            ),
          ],
        );
      },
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
    this.onStartNavigation,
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
  final VoidCallback? onStartNavigation;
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
  late BuildingReviewCollection _reviews =
      widget.reviews ??
      const BuildingReviewCollection(items: [], isMock: false);
  bool _reviewsLoading = false;
  String? _reviewsError;
  final Set<String> _settledSections = {};
  Timer? _pageLoadTimeout;
  bool _pageLoadTimedOut = false;
  bool _heroSettled = false;
  bool _heroPreloadStarted = false;

  void _handleClose() {
    if (_closing) return;
    _closing = true;
    widget.onClose();
  }

  @override
  void initState() {
    super.initState();
    unawaited(_readSaved());
    if (widget.reviews == null) {
      unawaited(_loadReviews());
    } else {
      _settledSections.add('reviews');
    }
    if (widget.fullPage) {
      _pageLoadTimeout = Timer(const Duration(seconds: 12), () {
        if (mounted) setState(() => _pageLoadTimedOut = true);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.fullPage && !_heroPreloadStarted) {
      _heroPreloadStarted = true;
      unawaited(_preloadHero());
    }
  }

  @override
  void dispose() {
    _pageLoadTimeout?.cancel();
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
      if (mounted) {
        setState(() {
          _reviewsLoading = false;
          _settledSections.add('reviews');
        });
      }
    }
  }

  Future<void> _preloadHero() async {
    final source = widget.building.images.firstOrNull;
    if (source != null && source.trim().isNotEmpty) {
      try {
        final provider = source.startsWith('assets/')
            ? AssetImage(source) as ImageProvider
            : NetworkImage(source);
        await precacheImage(provider, context);
      } catch (_) {
        // A failed image is considered settled; the gallery renders its error UI.
      }
    }
    if (mounted) setState(() => _heroSettled = true);
  }

  void _markSectionSettled(String section) {
    if (!mounted || _settledSections.contains(section)) return;
    setState(() => _settledSections.add(section));
  }

  bool get _pageContentReady =>
      _pageLoadTimedOut ||
      (_heroSettled &&
          _settledSections.containsAll(const {
            'reviews',
            'promotions',
            'recommendations',
            'events',
          }));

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
    final images = widget.building.images;
    if (images.isEmpty) return;
    openBuildingPhotos(
      context,
      [for (final url in images) BuildingPhoto(url)],
      initialIndex: 0,
      title: widget.building.name,
    );
  }

  Future<void> _share() async {
    try {
      await BuildingShare.open(widget.building);
    } catch (_) {
      if (mounted) _error('Chưa mở được chia sẻ. Vui lòng thử lại.');
    }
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
                  elevation: 0,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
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
                      return ColoredBox(
                        color: Colors.white,
                        child: Column(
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
                                      20 + widget.bottomInset,
                                    ),
                                    sliver: expanded
                                        ? SliverList.list(
                                            children: [
                                              ..._detailItems(),
                                              const SizedBox(height: 20),
                                              BuildingPrimaryActions(
                                                onExplore: _openMap,
                                                onDirections:
                                                    widget.onStartDirections ??
                                                    (_directions == null
                                                        ? null
                                                        : () => _open(
                                                            _directions!,
                                                          )),
                                              ),
                                            ],
                                          )
                                        : SliverToBoxAdapter(child: summary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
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
    final content = ListView(
      key: const ValueKey('building-details-scroll'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: _detailItems(),
    );
    return Stack(
      children: [
        IgnorePointer(
          ignoring: !_pageContentReady,
          child: AnimatedOpacity(
            opacity: _pageContentReady ? 1 : 0,
            duration: const Duration(milliseconds: 220),
            child: content,
          ),
        ),
        if (!_pageContentReady)
          const Positioned.fill(child: _BuildingDetailsPageSkeleton()),
      ],
    );
  }

  List<Widget> _detailItems() {
    final building = widget.building;
    final description = building.description?.trim();
    final hotline = building.hotline?.trim();
    return [
      BuildingPhotoGallery(
        key: ValueKey('building-gallery:${building.id}'),
        title: building.name,
        photos: [for (final url in building.images) BuildingPhoto(url)],
      ),
      const SizedBox(height: 12),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(building.name, style: const MapLabelStyle.buildingTitle()),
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
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Icon(
              _saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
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
              style: const MapText.body(color: WfDashColors.textSecondary),
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      _buildingInfoStrip(context),
      const SizedBox(height: 16),
      _detailActions(),
      const SizedBox(height: 16),
      const Divider(height: 1),
      BuildingPromotionsSection(
        buildingId: building.id,
        buildingName: building.name,
        onLoadSettled: () => _markSectionSettled('promotions'),
      ),
      _directoryLink(),
      BuildingFeaturedPois(
        title: 'Dành cho bạn',
        subtitle: 'Theo sở thích của bạn',
        showViewAll: false,
        building: building,
        onViewAll: _openShops,
        source: widget.recommendationSource,
        onLoadSettled: () => _markSectionSettled('recommendations'),
      ),
      const Divider(height: 1),
      const SizedBox(height: 16),
      BuildingEventsSection(
        building: building,
        source: widget.eventSource,
        onLoadSettled: () => _markSectionSettled('events'),
      ),
      if (description != null && description.isNotEmpty) ...[
        const Divider(height: 32),
        _pageHeading('Giới thiệu'),
        const SizedBox(height: 10),
        _pageDescription(description),
      ],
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
        Text(_reviewsError!, style: const TextStyle(color: Color(0xFF53627C))),
        TextButton(onPressed: _loadReviews, child: const Text('Thử lại')),
      ],
      const SizedBox(height: 24),
      _pageHeading('Thông tin liên hệ'),
      const SizedBox(height: 8),
      _pageContact(
        Icons.call_outlined,
        hotline?.isNotEmpty == true ? hotline! : 'Chưa cập nhật hotline',
        hotline?.isNotEmpty == true
            ? () => _open(Uri(scheme: 'tel', path: hotline))
            : null,
      ),
      _pageContact(
        Icons.language_outlined,
        _website?.host ?? 'Chưa cập nhật website',
        _website == null ? null : () => _open(_website!),
      ),
    ];
  }

  Widget _detailActions() => Row(
    children: [
      Expanded(
        child: FilledButton.icon(
          onPressed: widget.isRouting
              ? null
              : widget.onStartDirections ??
                    (_directions == null ? null : () => _open(_directions!)),
          icon: const Icon(Icons.near_me_outlined, size: 20),
          label: const Text('Chỉ đường'),
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: TextButton.icon(
          onPressed: widget.isRouting
              ? null
              : widget.onStartNavigation ??
                    widget.onStartDirections ??
                    (_directions == null ? null : () => _open(_directions!)),
          icon: const Icon(Icons.navigation_rounded, size: 20),
          label: const Text('Bắt đầu'),
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 48),
            backgroundColor: const Color(0xFFE0ECF9),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),
      const SizedBox(width: 8),
      IconButton.filledTonal(
        tooltip: 'Chia sẻ',
        onPressed: _share,
        icon: const Icon(Icons.ios_share_outlined, size: 20),
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          backgroundColor: const Color(0xFFF0F4FA),
        ),
      ),
    ],
  );

  Widget _directoryLink() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      LayoutBuilder(
        builder: (context, bounds) {
          const title = Text('Cửa hàng & tiện ích', style: MapText.cardTitle());
          final action = TextButton(
            onPressed: _openShops,
            child: const Text('Xem tất cả'),
          );
          if (bounds.maxWidth < 340 ||
              MediaQuery.textScalerOf(context).scale(14) > 20) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [title, action],
            );
          }
          return Row(
            children: [
              const Expanded(child: title),
              action,
            ],
          );
        },
      ),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.layers_outlined, color: _blue),
        title: const Text('Xem sơ đồ cửa hàng theo tầng'),
        trailing: const Icon(Icons.chevron_right),
        onTap: _openShops,
      ),
    ],
  );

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
      color: const Color(0xFFF2F6FC),
      borderRadius: BorderRadius.circular(12),
    ),
    child: LayoutBuilder(
      builder: (context, constraints) {
        // Current published centers use Vietnam local time (UTC+7).
        final open = buildingIsOpen(
          widget.building.openingTime,
          widget.building.closingTime,
          DateTime.now().toUtc().add(const Duration(hours: 7)),
        );
        final hours = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (open != null) ...[
              Row(
                children: [
                  Icon(
                    Icons.circle,
                    size: 8,
                    color: open
                        ? const Color(0xFF15803D)
                        : WfDashColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      open ? 'Đang mở cửa' : 'Đã đóng cửa',
                      style: TextStyle(
                        fontSize: 14,
                        color: open
                            ? const Color(0xFF15803D)
                            : WfDashColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
            ],
            _pageMeta(Icons.schedule_outlined, _hours),
          ],
        );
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

  Widget _pageContact(IconData icon, String label, VoidCallback? onTap) =>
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
          color: Colors.transparent,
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
