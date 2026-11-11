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
import 'package:wayflo_mobile/core/widgets/wayflo_favorite_icon.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/features/favorites/data/favorites_source.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/core/widgets/place_detail_primitives.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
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
  });

  final BuildingModel building;
  final BuildingReviewCollection? reviews;
  final ReviewSource? reviewSource;
  final VisitorEventSource? eventSource;
  final Future<Result<UserAccount>> Function()? profileLoader;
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
        });
      }
    }
  }

  Future<void> _writeBuildingReview([int rating = 5]) async {
    if (_reviewsLoading) return;
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => VisitorReviewComposerPage(
          buildingId: widget.building.id,
          placeName: widget.building.name,
          placeImageUrl: widget.building.images.isEmpty
              ? null
              : widget.building.images.first,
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

  void _openShops({int tab = 0}) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => Building3DPage(
        initialCatalogTab: tab,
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
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) => Material(
                    key: const ValueKey('building-map-sheet-surface'),
                    color: WayFloTokens.bgPrimary,
                    elevation: 0,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(
                        _controller.isAttached && _controller.size >= .98
                            ? 0
                            : 28,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: child,
                  ),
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
                        saved: _savedReady ? _saved : null,
                        onSaved: _savedReady && !_saving ? _toggleSaved : null,
                        onDetails: () => _setSheetExtent(
                          scroll,
                          expanded ? resting : expandedSize,
                        ),
                        expanded: expanded,
                        onPhotos: building.images.isEmpty ? null : _showPhotos,
                      );
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          if (expanded)
                            const Positioned.fill(
                              child: ContinuousPageBackground(
                                force: true,
                                child: SizedBox.expand(),
                              ),
                            ),
                          Column(
                            children: [
                              _SheetHandle(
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
                              Expanded(
                                child: NotificationListener<ScrollEndNotification>(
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
                                        SliverLayoutBuilder(
                                          builder: (context, viewport) {
                                            final header = Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal:
                                                        WayFloTokens.pageInset,
                                                  ),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.stretch,
                                                children: _detailHeader(),
                                              ),
                                            );
                                            final scale =
                                                MediaQuery.textScalerOf(
                                                  context,
                                                ).scale(16) /
                                                16;
                                            return viewport
                                                        .viewportMainAxisExtent >=
                                                    240 * scale
                                                ? PinnedHeaderSliver(
                                                    child: ColoredBox(
                                                      color:
                                                          WayFloTokens.bgTint,
                                                      child: header,
                                                    ),
                                                  )
                                                : SliverToBoxAdapter(
                                                    child: header,
                                                  );
                                          },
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
    Row(
      children: [
        AppBackButton(tooltip: widget.backLabel, onPressed: _handleClose),
        const Spacer(),
        WayFloIconButton(
          label: _saved ? 'Bỏ lưu tòa nhà' : 'Lưu tòa nhà',
          onPressed: _savedReady && !_saving ? _toggleSaved : null,
          favoriteIcon: WayFloFavoriteIcon(
            saved: _savedReady ? _saved : null,
            size: 22,
          ),
        ),
      ],
    ),
    const SizedBox(height: 4),
    Text(
      widget.building.name,
      style: widget.fullPage
          ? WayFloTypography.title1
          : Theme.of(context).textTheme.headlineLarge?.copyWith(
              fontWeight: WayFloTypography.extraBold,
              color: WayFloTokens.ink,
            ),
    ),
    const SizedBox(height: 8),
  ];

  List<Widget> _detailItems({bool includeHeader = true}) {
    final building = widget.building;
    final description = building.description?.trim();
    final hotline = building.hotline?.trim();
    return [
      if (includeHeader) ..._detailHeader(),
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
      const SizedBox(height: 18),
      _detailActions(),
      const SizedBox(height: 20),
      BuildingPhotoGallery(
        key: ValueKey('building-gallery:${building.id}'),
        title: building.name,
        photos: [for (final url in building.images) BuildingPhoto(url)],
      ),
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
      const SizedBox(height: 28),
      const Divider(height: 1, color: WayFloTokens.borderSubtle),
      const SizedBox(height: 24),
      BuildingFeaturedPois(
        building: building,
        onViewAll: _openShops,
        onViewAllForYou: () => _openShops(tab: 1),
        source: widget.recommendationSource,
        splitByKind: true,
      ),
      const Divider(height: 1, color: WayFloTokens.borderSubtle),
      const SizedBox(height: 16),
      BuildingEventsSection(building: building, source: widget.eventSource),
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
    final view3d = BuildingView3DButton(
      buttonKey: const ValueKey('building-action-3d'),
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
              style: WayFloTypography.body.copyWith(
                color: open == true
                    ? WayFloTokens.successText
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
