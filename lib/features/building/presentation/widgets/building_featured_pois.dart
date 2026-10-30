import 'package:flutter/material.dart';
import 'dart:async';
import 'package:wayflo_mobile/features/building/data/datasources/building_poi_source.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_models.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_source.dart';
import 'package:wayflo_mobile/features/recommendation/presentation/recommendation_controller.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';

class BuildingFeaturedPois extends StatefulWidget {
  const BuildingFeaturedPois({
    super.key,
    required this.building,
    required this.onViewAll,
    this.source,
    this.onOpenPoi,
    this.photoLoader,
    this.title = 'Cửa hàng & tiện ích',
    this.subtitle,
    this.showViewAll = true,
    this.onLoadSettled,
  });
  final BuildingModel building;
  final String title;
  final String? subtitle;
  final bool showViewAll;
  final VoidCallback onViewAll;
  final RecommendationSource? source;
  final ValueChanged<PoiRecommendation>? onOpenPoi;
  final Future<List<String>> Function(PoiRecommendation)? photoLoader;
  final VoidCallback? onLoadSettled;

  @override
  State<BuildingFeaturedPois> createState() => _BuildingFeaturedPoisState();
}

class _BuildingFeaturedPoisState extends State<BuildingFeaturedPois> {
  final _photos = <String, String?>{};
  final _requestedPhotos = <String>{};
  var _pendingPhotos = 0;
  var _settledNotified = false;
  late final RecommendationController _controller = RecommendationController(
    source: widget.source ?? AppDependencies.recommendations,
    surface: RecommendationSurface.building,
    buildingId: widget.building.id,
    limit: 5,
    attribution: AppDependencies.recommendationAttribution,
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
    _controller.pick(poi, kind);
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
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) {
      final unique = <String, (PoiRecommendation, RecommendationSectionKind)>{};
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
          unique.putIfAbsent(poi.id, () => (poi, kind));
        }
      }
      final items = unique.values.take(5).toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.showViewAll)
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                Text(widget.title, style: const MapText.cardTitle()),
                TextButton(
                  onPressed: widget.onViewAll,
                  child: const Text('Xem tất cả'),
                ),
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(widget.title, style: const MapText.cardTitle()),
                if (widget.subtitle case final subtitle?) ...[
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      '· $subtitle',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const MapText.body(
                        color: WfDashColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                _controller.status == RecommendationStatus.loading
                    ? 'Đang tải địa điểm nổi bật…'
                    : 'Khám phá địa điểm trong tòa nhà',
                style: const MapText.caption(color: WfDashColors.textSecondary),
              ),
            )
          else ...[
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = ((constraints.maxWidth - 20) / 3).clamp(
                  112.0,
                  150.0,
                );
                final scale = MediaQuery.textScalerOf(context);
                return SizedBox(
                  height: 306 + (scale.scale(16) - 16).clamp(0, 24) * 5,
                  child: ListView.separated(
                    key: const ValueKey('building-featured-pois'),
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(bottom: 8),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final (poi, kind) = items[index];
                      return SizedBox(
                        width: width,
                        child: _card(poi, () => _open(poi, kind)),
                      );
                    },
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
          ],
        ],
      );
    },
  );

  Widget _card(PoiRecommendation poi, VoidCallback onTap) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFDCE7F8)),
    ),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 132,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _photo(poi)?.isNotEmpty == true
                      ? Image.network(
                          _photo(poi)!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _fallback(),
                        )
                      : _fallback(),
                  if (poi.activePromotionCount > 0)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: WfDashColors.primary,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Có ưu đãi',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    poi.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const MapText.cardTitle(),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      poi.subtitle,
                      if (poi.floorName?.isNotEmpty == true &&
                          !poi.subtitle.contains(poi.floorName!))
                        poi.floorName!,
                    ].where((s) => s.isNotEmpty).join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const MapText.caption(
                      color: WfDashColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (poi.rating != null && poi.rating! > 0)
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: Color(0xFFFFA800),
                          size: 18,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          poi.rating!.toStringAsFixed(1).replaceAll('.', ','),
                          style: const MapText.caption(),
                        ),
                      ],
                    )
                  else
                    const Text(
                      'Chưa có đánh giá',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MapText.caption(color: WfDashColors.textSecondary),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        color: Color(0xFFFFA800),
                        size: 15,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          _reason(poi),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const MapText.caption(
                            color: WfDashColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  String _reason(PoiRecommendation poi) {
    final reason = poi.reason?.trim();
    if (reason?.isNotEmpty == true) return reason!;
    final category = poi.subtitle.trim();
    return category.isEmpty ? 'Phù hợp với bạn' : 'Hợp sở thích $category';
  }

  Widget _fallback() => const ColoredBox(
    color: Color(0xFFEAF3FF),
    child: Center(
      child: Text(
        'Chưa có ảnh',
        style: MapText.caption(color: WfDashColors.textSecondary),
      ),
    ),
  );
}
