import 'package:wayflo_mobile/core/analytics/view_source.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_network_image.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'package:wayflo_mobile/features/building/data/datasources/building_poi_source.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_models.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_source.dart';
import 'package:wayflo_mobile/features/recommendation/presentation/recommendation_controller.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';
import 'building_content_shelf.dart';

class BuildingFeaturedPois extends StatefulWidget {
  const BuildingFeaturedPois({
    super.key,
    required this.building,
    required this.onViewAll,
    this.onViewAllForYou,
    this.source,
    this.onOpenPoi,
    this.photoLoader,
    this.title = 'Cửa hàng & tiện ích',
    this.subtitle,
    this.showViewAll = true,
    this.onLoadSettled,
    this.splitByKind = false,
  });
  final BuildingModel building;
  final String title;
  final String? subtitle;
  final bool showViewAll;
  final VoidCallback onViewAll;
  final VoidCallback? onViewAllForYou;
  final RecommendationSource? source;
  final ValueChanged<PoiRecommendation>? onOpenPoi;
  final Future<List<String>> Function(PoiRecommendation)? photoLoader;
  final VoidCallback? onLoadSettled;
  final bool splitByKind;

  @override
  State<BuildingFeaturedPois> createState() => _BuildingFeaturedPoisState();
}

class _BuildingFeaturedPoisState extends State<BuildingFeaturedPois>
    with AutomaticKeepAliveClientMixin {
  final _photos = <String, String?>{};
  final _requestedPhotos = <String>{};
  var _pendingPhotos = 0;
  var _settledNotified = false;
  late final RecommendationController _controller = RecommendationController(
    source: widget.source ?? AppDependencies.recommendations,
    surface: RecommendationSurface.building,
    buildingId: widget.building.id,
    limit: 5,
  );

  @override
  void initState() {
    super.initState();
    _controller.addListener(_loadPhotos);
    _controller.load();
  }

  @override
  void dispose() {
    _controller.removeListener(_loadPhotos);
    _controller.dispose();
    super.dispose();
  }

  void _loadPhotos() {
    if (_controller.status == RecommendationStatus.failed) {
      _notifySettled();
      return;
    }
    if (_controller.status != RecommendationStatus.ready) return;
    final unique = <String, PoiRecommendation>{};
    for (final kind in [
      RecommendationSectionKind.popular,
      RecommendationSectionKind.forYou,
    ]) {
      for (final poi
          in _controller.data
                  .section(kind)
                  ?.items
                  .whereType<PoiRecommendation>() ??
              <PoiRecommendation>[]) {
        if (poi.buildingId != null && poi.buildingId != widget.building.id) {
          continue;
        }
        unique.putIfAbsent(poi.id, () => poi);
      }
    }
    for (final poi in unique.values.take(5)) {
      if (poi.imageUrl?.isNotEmpty == true || !_requestedPhotos.add(poi.id)) {
        continue;
      }
      _pendingPhotos++;
      unawaited(_loadPhoto(poi));
    }
    _notifySettledIfReady();
  }

  Future<void> _loadPhoto(PoiRecommendation poi) async {
    try {
      final images =
          await (widget.photoLoader?.call(poi) ??
              ApiBuildingPoiSource.visitor(AppDependencies.dioClient.dio)
                  .detail(widget.building.id, poi.id)
                  .then((detail) => detail.metadata.images));
      if (mounted) {
        setState(
          () => _photos[poi.id] = images
              .where((url) => url.trim().isNotEmpty)
              .firstOrNull,
        );
      }
    } catch (_) {
      if (mounted) setState(() => _photos[poi.id] = null);
    } finally {
      _pendingPhotos--;
      _notifySettledIfReady();
    }
  }

  void _notifySettledIfReady() {
    if (_controller.status == RecommendationStatus.ready &&
        _pendingPhotos == 0) {
      _notifySettled();
    }
  }

  void _notifySettled() {
    if (_settledNotified) return;
    _settledNotified = true;
    widget.onLoadSettled?.call();
  }

  String? _photo(PoiRecommendation poi) => poi.imageUrl ?? _photos[poi.id];

  void _open(PoiRecommendation poi, RecommendationSectionKind kind) {
    if (widget.onOpenPoi != null) {
      widget.onOpenPoi!(poi);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VisitorPoiDetailPage(
          poi: poi.toVisitorPoi(),
          building: widget.building,
          imageUrl: _photo(poi),
          viewSource: ViewSource.recommendation,
        ),
      ),
    );
  }

  // These few async sections belong to the open detail session. Recreating
  // them as sliver children scroll away restarts loading and changes geometry.
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return _buildContent(context);
  }

  Widget _buildContent(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) {
      if (widget.splitByKind) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _shelf(
              context,
              kind: RecommendationSectionKind.forYou,
              title: 'Dành cho bạn',
              subtitle: _controller.data.personalized
                  ? 'Gợi ý theo sở thích và hoạt động của bạn'
                  : 'Gợi ý cá nhân dành riêng cho bạn',
              emptyMessage: _controller.status == RecommendationStatus.failed
                  ? 'Chưa tải được gợi ý dành cho bạn.'
                  : 'Chưa có đủ dữ liệu để tạo gợi ý riêng cho bạn.',
            ),
            const SizedBox(height: 18),
            const Divider(height: 1, color: WayFloTokens.borderSubtle),
            const SizedBox(height: 24),
            _storeDirectory(context),
          ],
        );
      }
      final items = _mergedItems();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BuildingShelfHeader(
            title: widget.title,
            subtitle: widget.subtitle,
            onViewAll: widget.showViewAll ? widget.onViewAll : null,
          ),
          _itemsBody(
            context,
            items,
            key: const ValueKey('building-featured-pois'),
            emptyMessage: 'Khám phá địa điểm trong tòa nhà',
          ),
        ],
      );
    },
  );

  List<(PoiRecommendation, RecommendationSectionKind)> _itemsFor(
    RecommendationSectionKind kind,
  ) => [
    for (final poi
        in _controller.data
                .section(kind)
                ?.items
                .whereType<PoiRecommendation>() ??
            <PoiRecommendation>[])
      if (poi.buildingId == null || poi.buildingId == widget.building.id)
        (poi, kind),
  ].take(5).toList();

  List<(PoiRecommendation, RecommendationSectionKind)> _mergedItems() {
    final unique = <String, (PoiRecommendation, RecommendationSectionKind)>{};
    for (final kind in [
      RecommendationSectionKind.popular,
      RecommendationSectionKind.forYou,
    ]) {
      for (final entry in _itemsFor(kind)) {
        unique.putIfAbsent(entry.$1.id, () => entry);
      }
    }
    return unique.values.take(5).toList();
  }

  Widget _storeDirectory(BuildContext context) {
    final items = _itemsFor(RecommendationSectionKind.popular);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BuildingShelfHeader(
          title: 'Cửa hàng & tiện ích',
          subtitle: null,
          onViewAll: widget.onViewAll,
        ),
        _itemsBody(
          context,
          items,
          key: const ValueKey('building-popular-pois'),
          emptyMessage: 'Chưa có địa điểm nổi bật để hiển thị.',
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _shelf(
    BuildContext context, {
    required RecommendationSectionKind kind,
    required String title,
    required String subtitle,
    required String emptyMessage,
  }) {
    final items = _itemsFor(kind);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BuildingShelfHeader(
          title: title,
          subtitle: subtitle,
          onViewAll: widget.onViewAllForYou ?? widget.onViewAll,
        ),
        _itemsBody(
          context,
          items,
          key: ValueKey('building-${kind.name}-pois'),
          emptyMessage: emptyMessage,
        ),
      ],
    );
  }

  Widget _itemsBody(
    BuildContext context,
    List<(PoiRecommendation, RecommendationSectionKind)> items, {
    required Key key,
    required String emptyMessage,
  }) {
    if (items.isEmpty) {
      if (_controller.status == RecommendationStatus.loading) {
        return const Padding(
          padding: EdgeInsets.only(top: 12, bottom: 16),
          child: WayFloLoading(label: 'Đang tải địa điểm…'),
        );
      }
      return Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 16),
        child: Text(
          emptyMessage,
          style: WayFloTypography.caption.copyWith(
            color: WfDashColors.textSecondary,
          ),
        ),
      );
    }
    if (key == const ValueKey('building-forYou-pois')) {
      return LayoutBuilder(
        builder: (context, constraints) => SizedBox(
          height: BuildingContentShelf.immersiveHeight,
          child: ListView.separated(
            key: key,
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final (poi, kind) = items[index];
              return SizedBox(
                width: BuildingContentShelf.immersiveWidth(
                  constraints.maxWidth,
                ),
                child: InkWell(
                  onTap: () => _open(poi, kind),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (_photo(poi)?.isNotEmpty == true)
                          WayFloNetworkImage(
                            _photo(poi)!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _fallback(),
                          )
                        else
                          _fallback(),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                WayFloTokens.transparent,
                                WayFloTokens.mediaScrim,
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 12,
                          right: 12,
                          bottom: 12,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                poi.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: WayFloTypography.headline.copyWith(
                                  color: WayFloTokens.bgPrimary,
                                ),
                              ),
                              if (poi.floorName?.isNotEmpty == true)
                                Text(
                                  poi.floorName!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: WayFloTypography.caption.copyWith(
                                    color: WayFloTokens.bgPrimary,
                                  ),
                                ),
                              if (poi.reason?.isNotEmpty == true)
                                Text(
                                  poi.reason!,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: WayFloTypography.caption.copyWith(
                                    color: WayFloTokens.bgPrimary,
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
            },
          ),
        ),
      );
    }
    if (key == const ValueKey('building-popular-pois')) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final cardWidth = BuildingContentShelf.immersiveWidth(
            constraints.maxWidth,
          );
          return Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 20),
            child: SizedBox(
              height: BuildingContentShelf.immersiveHeight,
              child: ListView.separated(
                key: key,
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final (poi, kind) = items[index];
                  return SizedBox(
                    width: cardWidth,
                    child: Material(
                      color: WayFloTokens.bgTint,
                      borderRadius: BorderRadius.circular(16),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => _open(poi, kind),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (_photo(poi)?.isNotEmpty == true)
                              WayFloNetworkImage(
                                _photo(poi)!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => _fallback(),
                              )
                            else
                              _fallback(),
                            const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    WayFloTokens.transparent,
                                    WayFloTokens.mediaScrim,
                                  ],
                                  stops: [.35, 1],
                                ),
                              ),
                            ),
                            Positioned(
                              left: 12,
                              right: 12,
                              bottom: 14,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    poi.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: WayFloTypography.headline.copyWith(
                                      color: WayFloTokens.bgPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  if (poi.floorName?.isNotEmpty == true)
                                    Text(
                                      _floorLabel(poi.floorName!),
                                      style: WayFloTypography.caption.copyWith(
                                        color: WayFloTokens.bgPrimary,
                                      ),
                                    ),
                                  Text(
                                    _reason(poi, kind),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: WayFloTypography.caption.copyWith(
                                      color: WayFloTokens.bgPrimary,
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
                },
              ),
            ),
          );
        },
      );
    }
    return Column(
      children: [
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) => SizedBox(
            height: BuildingContentShelf.height(context),
            child: ListView.separated(
              key: key,
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(width: BuildingContentShelf.gap),
              itemBuilder: (context, index) {
                final (poi, kind) = items[index];
                return SizedBox(
                  width: BuildingContentShelf.cardWidth(constraints.maxWidth),
                  child: _card(poi, kind, () => _open(poi, kind)),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _card(
    PoiRecommendation poi,
    RecommendationSectionKind kind,
    VoidCallback onTap,
  ) => BuildingShelfCard(
    onTap: onTap,
    media: Stack(
      fit: StackFit.expand,
      children: [
        _photo(poi)?.isNotEmpty == true
            ? WayFloNetworkImage(
                _photo(poi)!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _fallback(),
              )
            : _fallback(),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.center,
              colors: [WayFloTokens.scrim, WayFloTokens.transparent],
            ),
          ),
        ),
        Positioned(top: 10, left: 10, child: _PoiHighlightBadge(kind: kind)),
      ],
    ),
    content: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          poi.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: WayFloTypography.headline,
        ),
        const SizedBox(height: 5),
        Text(
          [
            poi.subtitle,
            if (poi.floorName?.isNotEmpty == true &&
                !poi.subtitle.contains(poi.floorName!))
              _floorLabel(poi.floorName!),
          ].where((s) => s.isNotEmpty).join(' · '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: WayFloTypography.caption.copyWith(
            color: WfDashColors.textSecondary,
          ),
        ),
        const Spacer(),
        _cardFooter(context, poi, kind),
      ],
    ),
  );

  Widget _cardFooter(
    BuildContext context,
    PoiRecommendation poi,
    RecommendationSectionKind kind,
  ) {
    final rating = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          poi.rating != null && poi.rating! > 0
              ? Icons.star_rounded
              : Icons.star_outline_rounded,
          color: poi.rating != null && poi.rating! > 0
              ? WayFloTokens.ratingStar
              : WfDashColors.textSecondary,
          size: 18,
        ),
        const SizedBox(width: 3),
        Text(
          poi.rating != null && poi.rating! > 0
              ? poi.rating!.toStringAsFixed(1).replaceAll('.', ',')
              : 'Chưa có',
          style: poi.rating != null && poi.rating! > 0
              ? WayFloTypography.button
              : WayFloTypography.caption.copyWith(
                  color: WfDashColors.textSecondary,
                ),
        ),
      ],
    );
    final reason = Row(
      children: [
        Icon(
          kind == RecommendationSectionKind.popular
              ? Icons.trending_up_rounded
              : Icons.auto_awesome_rounded,
          color: WfDashColors.primary,
          size: 16,
        ),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            _reason(poi, kind),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: WayFloTypography.caption.copyWith(
              color: WfDashColors.textSecondary,
            ),
          ),
        ),
        const Icon(
          Icons.chevron_right_rounded,
          size: 20,
          color: WfDashColors.primary,
        ),
      ],
    );
    if (MediaQuery.textScalerOf(context).scale(15) > 20) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [rating, const SizedBox(height: 6), reason],
      );
    }
    return Row(
      children: [
        rating,
        const SizedBox(width: 9),
        Container(width: 1, height: 24, color: WfDashColors.cardBorder),
        const SizedBox(width: 9),
        Expanded(child: reason),
      ],
    );
  }

  String _reason(PoiRecommendation poi, RecommendationSectionKind kind) {
    final reason = poi.reason?.trim();
    if (reason?.isNotEmpty == true) return reason!;
    final category = poi.subtitle.trim();
    if (kind == RecommendationSectionKind.popular) {
      return category.isEmpty
          ? 'Được nhiều người quan tâm'
          : '$category được nhiều người quan tâm';
    }
    return category.isEmpty ? 'Phù hợp với bạn' : 'Hợp sở thích $category';
  }

  String _floorLabel(String value) => switch (value.trim().toLowerCase()) {
    'ground floor' => 'Tầng G',
    'first floor' => 'Tầng 1',
    'second floor' => 'Tầng 2',
    'third floor' => 'Tầng 3',
    'fourth floor' => 'Tầng 4',
    _ => value,
  };

  Widget _fallback() => ColoredBox(
    color: WayFloTokens.bgTint,
    child: Center(
      child: Text(
        'Chưa có ảnh',
        style: WayFloTypography.caption.copyWith(
          color: WfDashColors.textSecondary,
        ),
      ),
    ),
  );
}

class _PoiHighlightBadge extends StatelessWidget {
  const _PoiHighlightBadge({required this.kind});

  final RecommendationSectionKind kind;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: WfDashColors.primary,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          kind == RecommendationSectionKind.popular
              ? Icons.trending_up_rounded
              : Icons.auto_awesome_rounded,
          color: WayFloTokens.bgPrimary,
          size: 14,
        ),
        const SizedBox(width: 4),
        Text(
          kind == RecommendationSectionKind.popular
              ? 'Nổi bật'
              : 'Dành cho bạn',
          style: WayFloTypography.caption.copyWith(
            color: WayFloTokens.bgPrimary,
          ),
        ),
      ],
    ),
  );
}
