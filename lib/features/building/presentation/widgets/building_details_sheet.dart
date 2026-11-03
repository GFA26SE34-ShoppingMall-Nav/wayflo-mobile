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
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/core/widgets/place_detail_primitives.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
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
      body: BuildingDetailsSheet(
        building: building,
        distanceMeters: distanceMeters,
        onStartDirections: onStartDirections,
        onStartNavigation: onStartNavigation,
        favorites: favorites,
        recommendationSource: recommendationSource,
        fullPage: true,
        backLabel: backLabel,
        reviews: reviews,
        reviewSource: reviewSource,
        eventSource: eventSource,
        onClose: () => Navigator.of(context).pop(),
      ),
    ),
  );
}

class _BuildingHeroFallback extends StatelessWidget {
  const _BuildingHeroFallback();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0A84FF), Color(0xFF1266D4), Color(0xFF092B62)],
      ),
    ),
    child: Stack(
      children: [
        Positioned(
          right: -46,
          top: 36,
          child: Container(
            width: 190,
            height: 190,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Color(0x24FFFFFF), width: 34),
            ),
          ),
        ),
        Positioned(
          left: -70,
          bottom: -94,
          child: Container(
            width: 250,
            height: 250,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0x12FFFFFF),
            ),
          ),
        ),
        const Positioned(
          right: 28,
          bottom: 40,
          child: Icon(
            Icons.apartment_rounded,
            size: 112,
            color: Color(0x28FFFFFF),
          ),
        ),
      ],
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
    this.backLabel = 'Quay lại',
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
  final String backLabel;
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
  final _heroPages = PageController();
  int _heroIndex = 0;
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
    _heroPages.dispose();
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
      if (mounted) {
        setState(() => _saved = next);
        AppTopNotification.showSuccess(
          context,
          next ? 'Đã lưu tòa nhà.' : 'Đã bỏ lưu tòa nhà.',
        );
      }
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
                                            children: [..._detailItems()],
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
      padding: EdgeInsets.zero,
      children: _fullPageItems(context),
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

  List<Widget> _fullPageItems(BuildContext context) {
    final building = widget.building;
    final description = building.description?.trim();
    final hotline = building.hotline?.trim();
    final hasContact = hotline?.isNotEmpty == true || _website != null;
    return [
      _immersiveHero(context),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              building.name,
              style: Theme.of(
                context,
              ).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            BuildingRatingSummary(
              buildingName: building.name,
              reviews: _reviews,
              padding: EdgeInsets.zero,
            ),
            const SizedBox(height: 12),
            PlaceDetailInformationRow(
              icon: Icons.location_on_outlined,
              text: _address,
            ),
            const SizedBox(height: 16),
            _buildingInfoStrip(context),
            const SizedBox(height: 18),
            _detailActions(),
            const SizedBox(height: 20),
            if (description != null && description.isNotEmpty) ...[
              PlaceDetailExpandableIntro(
                description: description,
                expanded: _descriptionExpanded,
                onToggle: () => setState(
                  () => _descriptionExpanded = !_descriptionExpanded,
                ),
              ),
              const SizedBox(height: 20),
            ],
            if (hasContact) ...[
              _contactSection(hotline),
              const SizedBox(height: 24),
            ],
            const Divider(height: 1, color: WayFloTokens.borderSubtle),
            const SizedBox(height: 24),
            BuildingFeaturedPois(
              building: building,
              onViewAll: _openShops,
              source: widget.recommendationSource,
              splitByKind: true,
              onLoadSettled: () => _markSectionSettled('recommendations'),
            ),
            const Divider(height: 1, color: WayFloTokens.borderSubtle),
            const SizedBox(height: 20),
            BuildingEventsSection(
              building: building,
              source: widget.eventSource,
              onLoadSettled: () => _markSectionSettled('events'),
            ),
            BuildingReviewsSection(
              key: const ValueKey('building-reviews-section'),
              buildingName: building.name,
              reviews: _reviews,
              myReviewId: _reviews.myReview?.id,
              onWriteReview: _reviewsLoading ? null : _writeBuildingReview,
              hasOwnReview: _reviews.myReview != null,
              minimalPreview: true,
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
              TextButton(onPressed: _loadReviews, child: const Text('Thử lại')),
            ],
          ],
        ),
      ),
    ];
  }

  Widget _immersiveHero(BuildContext context) {
    final building = widget.building;
    final photos = [for (final url in building.images) BuildingPhoto(url)];
    final logo = building.logoUrl?.trim();
    final heroHeight = MediaQuery.textScalerOf(context).scale(16) > 22
        ? 340.0
        : 300.0;
    final view = View.of(context);
    final systemTop = view.padding.top / view.devicePixelRatio;
    return SizedBox(
      key: const ValueKey('building-immersive-hero'),
      height: heroHeight,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (photos.isNotEmpty)
            PageView.builder(
              key: ValueKey('building-hero-carousel:${building.id}'),
              controller: _heroPages,
              itemCount: photos.length,
              onPageChanged: (index) => setState(() => _heroIndex = index),
              itemBuilder: (context, index) => Semantics(
                button: true,
                label: 'Xem ảnh tòa nhà ${index + 1} trên ${photos.length}',
                child: InkWell(
                  onTap: () => openBuildingPhotos(
                    context,
                    photos,
                    initialIndex: index,
                    title: building.name,
                  ),
                  child: BuildingPhotoImage(
                    photo: photos[index],
                    decodeWidth: 900,
                    fallback: const _BuildingHeroFallback(),
                  ),
                ),
              ),
            )
          else if (logo?.isNotEmpty == true)
            BuildingPhotoImage(
              photo: BuildingPhoto(logo!),
              decodeWidth: 900,
              fallback: const _BuildingHeroFallback(),
            )
          else
            const _BuildingHeroFallback(),
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x26000000),
                    Color(0x17000000),
                    Color(0xD900102A),
                  ],
                  stops: [0, .48, 1],
                ),
              ),
            ),
          ),
          if (widget.fullPage)
            Positioned(
              top: systemTop + 4,
              left: 8,
              child: Material(
                color: const Color(0x52000000),
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: widget.backLabel,
                  onPressed: widget.onClose,
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          Positioned(
            top: systemTop + 4,
            right: 8,
            child: Material(
              color: const Color(0x52000000),
              shape: const CircleBorder(),
              child: IconButton(
                tooltip: _saved ? 'Bỏ lưu tòa nhà' : 'Lưu tòa nhà',
                onPressed: _savedReady && !_saving ? _toggleSaved : null,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(
                  _saved
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          if (photos.length > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 14,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var index = 0; index < photos.length; index++)
                    Semantics(
                      label: 'Ảnh ${index + 1} trên ${photos.length}',
                      selected: index == _heroIndex,
                      child: Container(
                        width: index == _heroIndex ? 9 : 7,
                        height: index == _heroIndex ? 9 : 7,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(
                            alpha: index == _heroIndex ? 1 : .55,
                          ),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _detailItems() {
    final building = widget.building;
    final description = building.description?.trim();
    final hotline = building.hotline?.trim();
    return [
      Stack(
        children: [
          BuildingPhotoGallery(
            key: ValueKey('building-gallery:${building.id}'),
            title: building.name,
            photos: [for (final url in building.images) BuildingPhoto(url)],
          ),
          Positioned(
            top: 10,
            right: 10,
            child: Material(
              color: Colors.white.withValues(alpha: .94),
              shape: const CircleBorder(),
              child: IconButton(
                tooltip: _saved ? 'Bỏ lưu tòa nhà' : 'Lưu tòa nhà',
                onPressed: _savedReady && !_saving ? _toggleSaved : null,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(
                  _saved
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: _saved ? _blue : WfDashColors.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Text(
        building.name,
        style: Theme.of(
          context,
        ).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 2),
      BuildingRatingSummary(
        buildingName: building.name,
        reviews: _reviews,
        padding: const EdgeInsets.symmetric(vertical: 4),
      ),
      const SizedBox(height: 10),
      PlaceDetailInformationRow(
        icon: Icons.location_on_outlined,
        text: _address,
      ),
      const SizedBox(height: 14),
      _buildingInfoStrip(context),
      if (description != null && description.isNotEmpty) ...[
        const SizedBox(height: 20),
        PlaceDetailExpandableIntro(
          description: description,
          expanded: _descriptionExpanded,
          onToggle: () =>
              setState(() => _descriptionExpanded = !_descriptionExpanded),
        ),
      ],
      const SizedBox(height: 18),
      _contactSection(hotline),
      const SizedBox(height: 16),
      _detailActions(),
      const SizedBox(height: 28),
      const Divider(height: 1, color: WayFloTokens.borderSubtle),
      const SizedBox(height: 24),
      BuildingFeaturedPois(
        building: building,
        onViewAll: _openShops,
        source: widget.recommendationSource,
        splitByKind: true,
        onLoadSettled: () => _markSectionSettled('recommendations'),
      ),
      const Divider(height: 1, color: WayFloTokens.borderSubtle),
      const SizedBox(height: 16),
      BuildingEventsSection(
        building: building,
        source: widget.eventSource,
        onLoadSettled: () => _markSectionSettled('events'),
      ),
      BuildingReviewsSection(
        key: const ValueKey('building-reviews-section'),
        buildingName: building.name,
        reviews: _reviews,
        myReviewId: _reviews.myReview?.id,
        onWriteReview: _reviewsLoading ? null : _writeBuildingReview,
        hasOwnReview: _reviews.myReview != null,
        minimalPreview: true,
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
    ];
  }

  Widget _contactSection(String? hotline) {
    final phone = hotline?.isNotEmpty == true ? hotline : null;
    final website = _website;
    return PlaceDetailContactSection(
      actions: [
        PlaceDetailContactAction(
          icon: Icons.call_outlined,
          label: 'Hotline',
          value: phone,
          onTap: phone == null
              ? null
              : () => _open(Uri(scheme: 'tel', path: phone)),
        ),
        PlaceDetailContactAction(
          icon: Icons.language_outlined,
          label: 'Website',
          value: website?.host,
          onTap: website == null ? null : () => _open(website),
        ),
      ],
    );
  }

  Widget _detailActions() {
    final directions = WayFloButton(
      key: const ValueKey('building-action-directions'),
      label: widget.isRouting ? 'Đang tìm…' : 'Chỉ đường',
      icon: Icons.near_me_outlined,
      compact: true,
      loading: widget.isRouting,
      onPressed: widget.isRouting
          ? null
          : widget.onStartDirections ??
                (_directions == null ? null : () => _open(_directions!)),
    );
    final view3d = WayFloButton(
      key: const ValueKey('building-action-3d'),
      label: 'Xem 3D',
      icon: Icons.view_in_ar_rounded,
      compact: true,
      tone: WayFloButtonTone.secondary,
      onPressed: _openMap,
    );
    return Row(
      children: [
        Expanded(child: directions),
        const SizedBox(width: 10),
        Expanded(child: view3d),
        const SizedBox(width: 8),
        WayFloIconButton(
          icon: Icons.ios_share_outlined,
          label: 'Chia sẻ',
          filled: true,
          onPressed: _share,
        ),
      ],
    );
  }

  Widget _buildingInfoStrip(BuildContext context) => Container(
    key: const ValueKey('building-info-strip'),
    padding: const EdgeInsets.all(WayFloTokens.space12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: WayFloTokens.radiusCard,
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: LayoutBuilder(
      builder: (context, constraints) {
        // Current published centers use Vietnam local time (UTC+7).
        final open = buildingIsOpen(
          widget.building.openingTime,
          widget.building.closingTime,
          DateTime.now().toUtc().add(const Duration(hours: 7)),
        );
        final status = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.circle,
              size: 9,
              color: open == true
                  ? WayFloTokens.success
                  : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 7),
            Text(
              open == null ? 'Chưa rõ' : (open ? 'Đang mở' : 'Đã đóng'),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: open == true
                    ? const Color(0xFF15803D)
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        );
        final hours = _pageMeta(Icons.schedule_outlined, _hours);
        final distance = _distance == null
            ? null
            : _pageMeta(Icons.near_me_outlined, _distance!);
        if (constraints.maxWidth < 310 ||
            MediaQuery.textScalerOf(context).scale(14) > 18) {
          return Wrap(
            spacing: 16,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [status, hours, ?distance],
          );
        }
        return Row(
          children: [
            status,
            _metaDivider(),
            Expanded(child: hours),
            if (distance != null) ...[_metaDivider(), distance],
          ],
        );
      },
    ),
  );

  Widget _metaDivider() => Container(
    width: 1,
    height: 22,
    margin: const EdgeInsets.symmetric(horizontal: 12),
    color: Theme.of(context).colorScheme.outlineVariant,
  );

  Widget _pageMeta(IconData icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(
        icon,
        size: 16,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      const SizedBox(width: 6),
      Flexible(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
    ],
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
