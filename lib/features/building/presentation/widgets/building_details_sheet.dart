import 'package:wayflo_mobile/core/widgets/continuous_page_background.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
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
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_source.dart';
import 'package:wayflo_mobile/features/reviews/data/review_source.dart';
import 'package:wayflo_mobile/features/reviews/presentation/visitor_review_pages.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/profile/domain/models/user_account.dart';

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
    this.profileLoader,
    this.buildingLoader,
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
  final Future<Result<UserAccount>> Function()? profileLoader;
  final Future<BuildingModel> Function(String id)? buildingLoader;

  @override
  Widget build(BuildContext context) => DashVisitorTheme(
    child: ContinuousPageBackground(
      force: true,
      child: Scaffold(
        backgroundColor: WayFloTokens.transparent,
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
          profileLoader: profileLoader,
          buildingLoader: buildingLoader,
          onClose: () => Navigator.of(context).pop(),
        ),
      ),
    ),
  );
}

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

/// The sheet still relayouts on every drag tick. Its expensive content
/// only rebuilds when presentation changes, not for every fractional extent.
class _SheetPresentationBuilder extends StatefulWidget {
  const _SheetPresentationBuilder({
    required this.controller,
    required this.restingExtent,
    required this.initiallyExpanded,
    required this.builder,
  });
  final DraggableScrollableController controller;
  final double restingExtent;
  final bool initiallyExpanded;
  final Widget Function(BuildContext, bool expanded, bool fullscreen) builder;
  @override
  State<_SheetPresentationBuilder> createState() =>
      _SheetPresentationBuilderState();
}

class _SheetPresentationBuilderState extends State<_SheetPresentationBuilder> {
  late (bool, bool) _presentation;
  (bool, bool) _read() {
    if (!widget.controller.isAttached) {
      return (widget.initiallyExpanded, widget.initiallyExpanded);
    }
    final size = widget.controller.size;
    return (size > widget.restingExtent + .06, size >= .98);
  }

  @override
  void initState() {
    super.initState();
    _presentation = _read();
    widget.controller.addListener(_changed);
  }

  void _changed() {
    final next = _read();
    if (next != _presentation) setState(() => _presentation = next);
  }

  @override
  void didUpdateWidget(covariant _SheetPresentationBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
    }
    _presentation = _read();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _presentation.$1, _presentation.$2);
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
    this.profileLoader,
    this.buildingLoader,
  });

  final BuildingModel building;
  final BuildingReviewCollection? reviews;
  final ReviewSource? reviewSource;
  final VisitorEventSource? eventSource;
  final Future<Result<UserAccount>> Function()? profileLoader;
  final Future<BuildingModel> Function(String id)? buildingLoader;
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
  BuildingModel? _loadedBuilding;
  BuildingModel get _building => _loadedBuilding ?? widget.building;
  int _buildingRequest = 0;

  Future<void> _loadBuildingPhotos() async {
    if (_building.images.isNotEmpty) return;
    final request = ++_buildingRequest;
    final id = widget.building.id;
    try {
      final detail =
          await (widget.buildingLoader ??
              AppDependencies.buildingRemoteDataSource.getBuilding)(id);
      if (mounted && request == _buildingRequest && detail.id == id) {
        setState(() => _loadedBuilding = detail);
      }
    } catch (_) {
      // Keep the available details usable if media cannot be refreshed.
    }
  }

  @override
  void didUpdateWidget(covariant BuildingDetailsSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.building != widget.building) {
      _buildingRequest++;
      _loadedBuilding = null;
      unawaited(_loadBuildingPhotos());
    }
  }

  final _controller = DraggableScrollableController();
  bool _saved = false;
  bool _saving = false;
  bool _savedReady = false;
  bool _closing = false;
  bool _handleDraggedDown = false;
  bool _sheetDraggedDown = false;
  double? _lastSheetExtent;
  late BuildingReviewCollection _reviews =
      widget.reviews ??
      const BuildingReviewCollection(items: [], isMock: false);
  bool _reviewsLoading = false;
  String? _reviewsError;
  UserAccount? _currentAccount;

  void _handleClose() {
    if (_closing) return;
    _closing = true;
    widget.onClose();
  }

  @override
  void initState() {
    super.initState();
    unawaited(_loadBuildingPhotos());
    unawaited(_readSaved());
    unawaited(_loadCurrentAccount());
    if (widget.reviews == null) {
      unawaited(_loadReviews());
    }
  }

  @override
  void dispose() {
    widget.navigationController?._collapse = null;
    _controller.dispose();
    super.dispose();
  }

  FavoritesSource get _favorites =>
      widget.favorites ?? AppDependencies.favorites;

  Future<void> _loadCurrentAccount() async {
    try {
      final result =
          await (widget.profileLoader ?? AppDependencies.getProfile.call)();
      if (!mounted) return;
      if (result case Success<UserAccount>(:final data)) {
        setState(() => _currentAccount = data);
      }
    } catch (_) {
      // Review actions remain usable when profile lookup fails.
    }
  }

  Future<void> _loadReviews() async {
    if (_reviewsLoading) return;
    setState(() {
      _reviewsLoading = true;
      _reviewsError = null;
    });
    try {
      final reviews = await (widget.reviewSource ?? AppDependencies.reviews)
          .buildingReviews(_building.id);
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
        });
      }
    }
  }

  Future<void> _writeBuildingReview([int rating = 5]) async {
    if (_reviewsLoading) return;
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => VisitorReviewComposerPage(
          buildingId: _building.id,
          placeName: _building.name,
          placeImageUrl: _building.images.isEmpty
              ? null
              : _building.images.first,
          initialRating: _reviews.myReview?.stars ?? rating,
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
        _saved = ids.buildingIds.contains(_building.id);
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
      await _favorites.setBuilding(_building.id, next);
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
    final building = _building;
    if (!building.hasCoordinates) return null;
    return Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '${building.latitude},${building.longitude}',
    });
  }

  Uri? get _website {
    final value = _building.website?.trim();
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
    final building = _building;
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

  String get _address => _building.address.isNotEmpty
      ? _building.address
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
    final images = _building.images;
    if (images.isEmpty) return;
    openBuildingPhotos(
      context,
      [for (final url in images) BuildingPhoto(url)],
      initialIndex: 0,
      title: _building.name,
    );
  }

  Future<void> _share() async {
    try {
      await BuildingShare.open(_building);
    } catch (_) {
      if (mounted) _error('Chưa mở được chia sẻ. Vui lòng thử lại.');
    }
  }

  void _openMap() => Navigator.of(context).push<void>(
    MaterialPageRoute(builder: (_) => Building3DPage(building: _building)),
  );

  void _openShops({int tab = 0}) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => Building3DPage(
        initialCatalogTab: tab,
        building: _building,
        recommendationSource: widget.recommendationSource,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (widget.fullPage) return _fullPage(context);
    final building = _building;
    return LayoutBuilder(
      builder: (context, box) {
        final resting =
            ((buildingPreviewRestingHeight(context) + widget.bottomInset) /
                    box.maxHeight)
                .clamp(.2, .88)
                .toDouble();
        const expandedSize = 1.0;
        return NotificationListener<DraggableScrollableNotification>(
          onNotification: (n) {
            final previous = _lastSheetExtent;
            if (previous != null) {
              if (n.extent < previous - .002) _sheetDraggedDown = true;
              if (n.extent > previous + .002) _sheetDraggedDown = false;
            }
            _lastSheetExtent = n.extent;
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
            snap: false,
            snapSizes: [resting],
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
              return DashVisitorTheme(
                child: _SheetPresentationBuilder(
                  controller: _controller,
                  restingExtent: resting,
                  initiallyExpanded: widget.initiallyExpanded,
                  builder: (context, expanded, fullscreen) {
                    final summary = MapBuildingPreview(
                      name: building.name,
                      address: _address,
                      hours: _hours,
                      isOpen: buildingIsOpen(
                        building.openingTime,
                        building.closingTime,
                        DateTime.now().toUtc().add(const Duration(hours: 7)),
                      ),
                      distance: _distance,
                      imageUrl: building.images.firstOrNull ?? building.logoUrl,
                      on3d: _openMap,
                      onDirections:
                          widget.onStartDirections ??
                          (_directions == null
                              ? null
                              : () => _open(_directions!)),
                      routing: widget.isRouting,
                      saved: _savedReady ? _saved : null,
                      onSaved: _savedReady && !_saving ? _toggleSaved : null,
                      onDetails: () => _setSheetExtent(
                        scroll,
                        expanded ? resting : expandedSize,
                      ),
                      expanded: expanded,
                      onPhotos: building.images.isEmpty ? null : _showPhotos,
                    );
                    return Material(
                      key: const ValueKey('building-map-sheet-surface'),
                      color: WayFloTokens.bgPrimary,
                      elevation: 0,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(fullscreen ? 0 : 28),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (expanded)
                            Positioned.fill(
                              child: OverflowBox(
                                alignment: Alignment.bottomCenter,
                                minHeight: box.maxHeight,
                                maxHeight: box.maxHeight,
                                child: const RepaintBoundary(
                                  key: ValueKey('building-sheet-background'),
                                  child: ContinuousPageBackground(
                                    force: true,
                                    child: SizedBox.expand(),
                                  ),
                                ),
                              ),
                            ),
                          Column(
                            children: [
                              Padding(
                                padding: EdgeInsets.only(
                                  top: fullscreen
                                      ? MediaQuery.paddingOf(context).top
                                      : 0,
                                ),
                                child: _SheetHandle(
                                  onExpand: () => _setSheetExtent(
                                    scroll,
                                    expanded ? resting : expandedSize,
                                  ),
                                  onDrag: (details) {
                                    if (!_controller.isAttached) return;
                                    if (details.delta.dy > 0) {
                                      _handleDraggedDown = true;
                                    }
                                    _controller.jumpTo(
                                      (_controller.size -
                                              details.delta.dy / box.maxHeight)
                                          .clamp(
                                            widget.dismissible ? 0.0 : resting,
                                            1.0,
                                          ),
                                    );
                                  },
                                  onDragEnd: (details) {
                                    if (!_controller.isAttached) return;
                                    final size = _controller.size;
                                    final dismiss =
                                        widget.dismissible &&
                                        (_handleDraggedDown ||
                                            (details.primaryVelocity ?? 0) > 0);
                                    _handleDraggedDown = false;
                                    if (dismiss) {
                                      _handleClose();
                                      return;
                                    }
                                    final target =
                                        size < (resting + expandedSize) / 2
                                        ? resting
                                        : expandedSize;
                                    _setSheetExtent(scroll, target);
                                  },
                                ),
                              ),
                              Expanded(
                                child:
                                    NotificationListener<ScrollEndNotification>(
                                      onNotification: (_) {
                                        if (widget.dismissible &&
                                            _sheetDraggedDown &&
                                            _controller.isAttached &&
                                            _controller.size < .98) {
                                          WidgetsBinding.instance
                                              .addPostFrameCallback((_) {
                                                if (mounted) _handleClose();
                                              });
                                        }
                                        _sheetDraggedDown = false;
                                        return false;
                                      },
                                      child: CustomScrollView(
                                        key: const ValueKey(
                                          'building-details-scroll',
                                        ),
                                        controller: scroll,
                                        slivers: [
                                          if (expanded)
                                            SliverToBoxAdapter(
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: WayFloTokens
                                                          .pageInset,
                                                    ),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment
                                                          .stretch,
                                                  children: _detailHeader(),
                                                ),
                                              ),
                                            ),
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
                                                      ..._detailItems(
                                                        includeHeader: false,
                                                      ),
                                                    ],
                                                  )
                                                : SliverToBoxAdapter(
                                                    child: summary,
                                                  ),
                                          ),
                                        ],
                                      ),
                                    ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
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
    return ListView(
      key: const ValueKey('building-details-scroll'),
      padding: EdgeInsets.zero,
      children: _fullPageItems(context),
    );
  }

  List<Widget> _fullPageItems(BuildContext context) {
    return [
      SizedBox(height: MediaQuery.paddingOf(context).top + 8),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: _detailItems(),
        ),
      ),
    ];
  }

  List<Widget> _detailHeader() => [
    if (widget.fullPage) ...[
      Row(
        children: [
          AppBackButton(tooltip: widget.backLabel, onPressed: _handleClose),
          const Expanded(
            child: Text(
              'Chi tiết tòa nhà',
              textAlign: TextAlign.center,
              style: WayFloTypography.headline,
            ),
          ),
          IconButton(
            tooltip: 'Chia sẻ',
            onPressed: _share,
            icon: const Icon(
              Icons.ios_share_outlined,
              color: WayFloTokens.brandBlue,
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
    ],
    MapBuildingPreview(
      name: _building.name,
      address: _address,
      imageUrl: _building.images.firstOrNull ?? _building.logoUrl,
      hours: _hours,
      distance: _distance,
      isOpen: buildingIsOpen(
        _building.openingTime,
        _building.closingTime,
        DateTime.now().toUtc().add(const Duration(hours: 7)),
      ),
      on3d: _openMap,
      onDirections:
          widget.onStartDirections ??
          (_directions == null ? null : () => _open(_directions!)),
      routing: widget.isRouting,
      saved: _savedReady ? _saved : null,
      onSaved: _savedReady && !_saving ? _toggleSaved : null,
      onPhotos: _building.images.isEmpty ? null : _showPhotos,
      expanded: true,
    ),
    const SizedBox(height: 12),
  ];

  List<Widget> _detailItems({bool includeHeader = true}) {
    final building = _building;
    final description = building.description?.trim();
    final hotline = building.hotline?.trim();
    return [
      if (includeHeader) ..._detailHeader(),
      BuildingRatingSummary(
        buildingName: building.name,
        reviews: _reviews,
        padding: const EdgeInsets.symmetric(vertical: 4),
      ),
      const SizedBox(height: 12),
      if (building.images.isNotEmpty) ...[
        const Divider(height: 24, color: WayFloTokens.borderSubtle),
        BuildingPhotoGallery(
          key: ValueKey('building-gallery:${building.id}'),
          title: building.name,
          photos: [for (final url in building.images) BuildingPhoto(url)],
        ),
      ],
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
      if (!widget.fullPage)
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _share,
            icon: const Icon(Icons.ios_share_outlined, size: 18),
            label: const Text('Chia sẻ tòa nhà'),
          ),
        ),
      const SizedBox(height: 28),
      const Divider(height: 1, color: WayFloTokens.borderSubtle),
      const SizedBox(height: 24),
      BuildingFeaturedPois(
        key: ValueKey('building-featured:${building.id}'),
        building: building,
        onViewAll: _openShops,
        onViewAllForYou: () => _openShops(tab: 1),
        source: widget.recommendationSource,
        splitByKind: true,
      ),
      const Divider(height: 1, color: WayFloTokens.borderSubtle),
      const SizedBox(height: 16),
      BuildingEventsSection(
        key: ValueKey('building-events:${building.id}'),
        building: building,
        source: widget.eventSource,
      ),
      BuildingReviewsSection(
        key: const ValueKey('building-reviews-section'),
        buildingName: building.name,
        reviews: _reviews,
        myReviewId: _reviews.myReview?.id,
        onWriteReview: _reviewsLoading ? null : () => _writeBuildingReview(),
        onRate: _reviewsLoading ? null : _writeBuildingReview,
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
        hasOwnReview: _reviews.myReview != null,
        previewLimit: 5,
      ),
      if (_reviewsLoading)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: WayFloLoading(label: 'Đang tải đánh giá…'),
        ),
      if (_reviewsError != null) ...[
        Text(
          _reviewsError!,
          style: const TextStyle(color: WayFloTokens.textMuted),
        ),
        TextButton(onPressed: _loadReviews, child: const Text('Thử lại')),
      ],
    ];
  }

  Widget _contactSection(String? hotline) {
    final phone = hotline?.isNotEmpty == true ? hotline : null;
    final website = _website;
    return PlaceDetailContactSection(
      horizontal: true,
      actions: [
        PlaceDetailContactAction(
          compact: true,
          icon: Icons.call_outlined,
          label: 'Hotline',
          value: phone,
          onTap: phone == null
              ? null
              : () => _open(Uri(scheme: 'tel', path: phone)),
        ),
        PlaceDetailContactAction(
          compact: true,
          icon: Icons.language_outlined,
          label: 'Website',
          value: website?.host,
          onTap: website == null ? null : () => _open(website),
        ),
      ],
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle({
    required this.onExpand,
    required this.onDrag,
    required this.onDragEnd,
  });
  final VoidCallback onExpand;
  final ValueChanged<DragEndDetails> onDragEnd;
  final ValueChanged<DragUpdateDetails> onDrag;
  @override
  Widget build(BuildContext context) => GestureDetector(
    onVerticalDragUpdate: onDrag,
    onVerticalDragEnd: onDragEnd,
    child: SizedBox(
      height: 40,
      child: Semantics(
        label: 'Mở rộng hoặc thu gọn chi tiết tòa nhà',
        button: true,
        child: Material(
          color: WayFloTokens.transparent,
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
