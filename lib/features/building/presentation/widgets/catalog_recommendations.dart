import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/flow_ui.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_models.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_source.dart';
import 'package:wayflo_mobile/features/recommendation/presentation/recommendation_controller.dart';
import '../../data/datasources/building_poi_source.dart';
import '../pages/building_poi_list_page.dart' show catalogFloorLabel;
import 'catalog_list_skeleton.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';

/// A sliver, not a tall Column: offscreen recommendations are never mounted.
class CatalogRecommendations extends StatefulWidget {
  const CatalogRecommendations({
    super.key,
    required this.buildingId,
    required this.kind,
    required this.onOpen,
    required this.floors,
    required this.categories,
    this.floorId,
    this.categoryId,
    this.keyword = '',
    this.source,
    this.controller,
    this.visibleLimit = 8,
    this.onShowMore,
  });
  final String buildingId, keyword;
  final String? floorId, categoryId;
  final RecommendationSectionKind kind;
  final List<PoiOption> floors, categories;
  final RecommendationSource? source;
  final RecommendationController? controller;
  final int visibleLimit;
  final VoidCallback? onShowMore;
  final ValueChanged<PoiRecommendation> onOpen;
  @override
  State<CatalogRecommendations> createState() => _CatalogRecommendationsState();
}

class _CatalogRecommendationsState extends State<CatalogRecommendations>
    with SingleTickerProviderStateMixin {
  late final controller =
      widget.controller ??
      RecommendationController(
        source: widget.source ?? AppDependencies.recommendations,
        surface: RecommendationSurface.building,
        buildingId: widget.buildingId,
        floorId: widget.floorId,
        limit: 8,
        attribution: AppDependencies.recommendationAttribution,
      );
  late final _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 140),
    value: controller.status == RecommendationStatus.ready ? 1 : 0,
  );
  late RecommendationStatus _previousStatus;
  bool _disableAnimations = false;
  int _localLimit = 8;

  @override
  void initState() {
    super.initState();
    // Initialize the ticker while this element is active, not from a late
    // network callback during a rapid tab replacement.
    _fade.value = controller.status == RecommendationStatus.ready ? 1 : 0;
    _previousStatus = controller.status;
    controller.addListener(_statusChanged);
    if (widget.controller == null) controller.load();
  }

  void _statusChanged() {
    final next = controller.status;
    if (next == RecommendationStatus.ready && _previousStatus != next) {
      if (_disableAnimations) {
        _fade.value = 1;
      } else {
        _fade.forward(from: 0);
      }
    }
    _previousStatus = next;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (_disableAnimations) {
      _fade.stop();
      _fade.value = 1;
    }
  }

  @override
  void dispose() {
    controller.removeListener(_statusChanged);
    _fade.dispose();
    if (widget.controller == null) controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      if (controller.status == RecommendationStatus.loading) {
        return const SliverToBoxAdapter(child: CatalogListSkeleton());
      }
      if (controller.status == RecommendationStatus.failed) {
        return SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Chưa tải được gợi ý. Danh sách tất cả vẫn có thể xem độc lập.',
              ),
              TextButton.icon(
                onPressed: controller.load,
                icon: const Icon(Icons.refresh),
                label: const Text('Tải lại gợi ý'),
              ),
            ],
          ),
        );
      }
      final query = widget.keyword.trim().toLowerCase();
      final allItems =
          controller.data
              .section(widget.kind)
              ?.items
              .whereType<PoiRecommendation>()
              .where(
                (p) =>
                    (p.buildingId == null ||
                        p.buildingId == widget.buildingId) &&
                    (widget.floorId == null || p.floorId == widget.floorId) &&
                    (widget.categoryId == null ||
                        p.categoryId == widget.categoryId) &&
                    p.name.toLowerCase().contains(query),
              )
              .toList() ??
          [];
      final visibleLimit = widget.onShowMore == null
          ? _localLimit
          : widget.visibleLimit;
      final items = allItems.take(visibleLimit).toList();
      final hasMore =
          allItems.length > visibleLimit || controller.hasMore(widget.kind);
      if (items.isEmpty && !hasMore) {
        return const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Text(
              'Chưa có gợi ý phù hợp. Thử bỏ bộ lọc hoặc xem tab Tất cả.',
            ),
          ),
        );
      }
      final categoryNames = {for (final c in widget.categories) c.id: c.name};
      final floorNames = {for (final f in widget.floors) f.id: f.name};
      final list = SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          if (index == items.length * 2) {
            return Padding(
              padding: const EdgeInsets.only(top: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (controller.moreLoading)
                    const CatalogListSkeleton(count: 2),
                  if (controller.moreFailed)
                    const Text(
                      'Chưa tải được thêm địa điểm. Các mục đã tải vẫn được giữ lại.',
                    ),
                  if (hasMore || controller.moreFailed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AppPrimaryButton(
                        text: controller.moreLoading
                            ? 'Đang tải…'
                            : controller.moreFailed
                            ? 'Thử lại'
                            : 'Xem thêm địa điểm',
                        icon: Icons.expand_more,
                        onPressed: controller.moreLoading
                            ? null
                            : () async {
                                if (allItems.length <= visibleLimit) {
                                  await controller.loadMore();
                                }
                                if (!mounted || controller.moreFailed) return;
                                if (widget.onShowMore
                                    case final VoidCallback callback) {
                                  callback();
                                } else {
                                  setState(() => _localLimit += 8);
                                }
                              },
                      ),
                    ),
                  Text(
                    widget.kind == RecommendationSectionKind.forYou
                        ? controller.data.personalized
                              ? 'Gợi ý dựa trên sở thích và hoạt động của bạn'
                              : 'Gợi ý khám phá · Chưa được cá nhân hóa'
                        : 'Gợi ý phổ biến do hệ thống đề xuất',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            );
          }
          if (index.isOdd) {
            return index == items.length * 2 - 1
                ? const SizedBox.shrink()
                : const Divider(indent: 76, height: 1);
          }
          final item = items[index ~/ 2];
          return FlowPoiRow(
            key: ValueKey('${widget.kind.name}:${item.id}'),
            catalog: true,
            title: item.name,
            subtitle: [
              categoryNames[item.categoryId],
              catalogFloorLabel(
                floorNames[item.floorId] ??
                    item.floorName ??
                    'Chưa cập nhật tầng',
              ),
            ].whereType<String>().join(' · '),
            imageUrl: item.logoUrl,
            onTap: () {
              controller.pick(item, widget.kind);
              widget.onOpen(item);
            },
          );
        }, childCount: items.length * 2 + 1),
      );
      // Fade only a newly loaded viewport, never two full lists over each other.
      return AnimatedBuilder(
        animation: _fade,
        child: list,
        builder: (context, child) =>
            SliverOpacity(opacity: _fade.value, sliver: child!),
      );
    },
  );
}
