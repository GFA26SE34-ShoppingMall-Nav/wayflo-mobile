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
import 'building_content_shelf.dart';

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
    this.splitByKind = false,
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
  final bool splitByKind;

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
            const SizedBox(height: 12),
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
          subtitle: 'Khám phá cửa hàng, dịch vụ và ưu đãi hiện có',
          onViewAll: widget.onViewAll,
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              _controller.status == RecommendationStatus.loading
                  ? 'Đang tải địa điểm…'
                  : 'Chưa có địa điểm nổi bật để hiển thị.',
              style: const MapText.caption(
                color: WfDashColors.textSecondary,
              ),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth < 330 ? 1 : 2;
              final width = columns == 1
                  ? constraints.maxWidth
                  : (constraints.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final (poi, kind) in items.take(4))
                    SizedBox(
                      width: width,
                      child: _storeCell(
                        poi,
                        () => _open(poi, kind),
                      ),
                    ),
                ],
              );
            },
          ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _storeCell(PoiRecommendation poi, VoidCallback onTap) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: WfDashColors.cardBorder),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 76),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            children: [
              ClipOval(
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: _photo(poi)?.isNotEmpty == true
                      ? Image.network(
                          _photo(poi)!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _storeFallback(),
                        )
                      : _storeFallback(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      poi.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const MapText.button(),
                    ),
                    if (poi.subtitle.trim().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        poi.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const MapText.caption(
                          color: WfDashColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: WfDashColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _storeFallback() => const ColoredBox(
    color: Color(0xFFEAF3FF),
    child: Icon(
      Icons.storefront_outlined,
      color: WfDashColors.primary,
      size: 22,
    ),
  );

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
          onViewAll: widget.onViewAll,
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
      return Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 16),
        child: Text(
          _controller.status == RecommendationStatus.loading
              ? 'Đang tải địa điểm…'
              : emptyMessage,
          style: const MapText.caption(color: WfDashColors.textSecondary),
        ),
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
            ? Image.network(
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
              colors: [Color(0x52000000), Colors.transparent],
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
          style: const MapText.cardTitle(),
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
          style: const MapText.caption(color: WfDashColors.textSecondary),
        ),
        const Spacer(),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (poi.rating != null && poi.rating! > 0) ...[
              const Icon(
                Icons.star_rounded,
                color: Color(0xFFFFA800),
                size: 18,
              ),
              const SizedBox(width: 3),
              Text(
                poi.rating!.toStringAsFixed(1).replaceAll('.', ','),
                style: const MapText.button(),
              ),
            ] else ...[
              const Icon(
                Icons.star_outline_rounded,
                color: WfDashColors.textSecondary,
                size: 18,
              ),
              const SizedBox(width: 4),
              const Text(
                'Chưa có',
                style: MapText.caption(color: WfDashColors.textSecondary),
              ),
            ],
            const SizedBox(width: 9),
            Container(width: 1, height: 24, color: WfDashColors.cardBorder),
            const SizedBox(width: 9),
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
                style: const MapText.caption(color: WfDashColors.textSecondary),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: WfDashColors.primary,
            ),
          ],
        ),
      ],
    ),
  );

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
          color: Colors.white,
          size: 14,
        ),
        const SizedBox(width: 4),
        Text(
          kind == RecommendationSectionKind.popular
              ? 'Nổi bật'
              : 'Dành cho bạn',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}
