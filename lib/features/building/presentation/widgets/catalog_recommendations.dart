import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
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
        return SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 24),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .78),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: WfDashColors.cardBorder),
              ),
              child: Column(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: WfDashColors.tint100,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      color: WfDashColors.primary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Chưa tìm thấy gợi ý phù hợp',
                    textAlign: TextAlign.center,
                    style: MapText.cardTitle(),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Thử chọn Tất cả tầng, bỏ lọc danh mục hoặc xem danh sách Tất cả.',
                    textAlign: TextAlign.center,
                    style: MapText.caption(
                      color: WfDashColors.textSecondary,
                    ),
                  ),
                ],
              ),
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
          return _PersonalizedPoiCard(
            key: ValueKey('${widget.kind.name}:${item.id}'),
            item: item,
            subtitle: [
              categoryNames[item.categoryId],
              catalogFloorLabel(
                floorNames[item.floorId] ??
                    item.floorName ??
                    'Chưa cập nhật tầng',
              ),
            ].whereType<String>().join(' · '),
            imageUrl: item.imageUrl ?? item.logoUrl,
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

class _PersonalizedPoiCard extends StatelessWidget {
  const _PersonalizedPoiCard({
    super.key,
    required this.item,
    required this.subtitle,
    required this.onTap,
    this.imageUrl,
  });

  final PoiRecommendation item;
  final String subtitle;
  final String? imageUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final rating = item.rating;
    final reason = item.reason?.trim();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: WfDashColors.cardBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 142),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 126,
                  child: imageUrl?.trim().isNotEmpty == true
                      ? AppImageThumbnail(
                          url: imageUrl,
                          width: 126,
                          height: 142,
                          radius: 0,
                          decodeWidth: 378,
                        )
                      : _PoiImageFallback(name: item.name),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const MapText.cardTitle(),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const MapText.body(
                            color: WfDashColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (rating != null && rating > 0)
                          Row(
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                color: Color(0xFFFFB000),
                                size: 19,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                rating.toStringAsFixed(1).replaceAll('.', ','),
                                style: const MapText.button(),
                              ),
                            ],
                          )
                        else
                          const Text(
                            'Chưa có đánh giá',
                            style: MapText.caption(
                              color: WfDashColors.textSecondary,
                            ),
                          ),
                        const SizedBox(height: 9),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: WfDashColors.tint100,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.auto_awesome_rounded,
                                size: 14,
                                color: WfDashColors.primary,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  reason?.isNotEmpty == true
                                      ? reason!
                                      : 'Hợp sở thích của bạn',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const MapText.caption(
                                    color: WfDashColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: WfDashColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PoiImageFallback extends StatelessWidget {
  const _PoiImageFallback({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: WfDashColors.tint100,
    child: Center(
      child: Text(
        name.trim().isEmpty ? 'WF' : name.trim().characters.first.toUpperCase(),
        style: const MapText.pageTitle(color: WfDashColors.primary),
      ),
    ),
  );
}
