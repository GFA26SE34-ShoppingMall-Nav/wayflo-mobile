import 'package:wayflo_mobile/core/widgets/wayflo_overlays.dart';
import 'package:wayflo_mobile/core/analytics/view_source.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_network_image.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_editorial_ui.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/reference_ui.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_models.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_source.dart';
import 'package:wayflo_mobile/features/recommendation/presentation/recommendation_controller.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';

enum RecommendationLayout { strip, list, photoStrip }

class RecommendationBlock extends StatefulWidget {
  const RecommendationBlock({
    required this.surface,
    super.key,
    this.buildingId,
    this.building,
    this.floorId,
    this.poiId,
    this.limit,
    this.source,
    this.kinds,
    this.layout = RecommendationLayout.strip,
    this.onQuery,
    this.padding = EdgeInsets.zero,
    this.onPoiOpened,
    this.onPoiSelected,
    this.maxSections,
    this.showStatus = false,
    this.editorial = false,
    this.showSectionTitles = true,
  });

  final RecommendationSurface surface;
  final String? buildingId, floorId, poiId;
  final BuildingModel? building;
  final int? limit;
  final RecommendationSource? source;
  final Set<RecommendationSectionKind>? kinds;
  final RecommendationLayout layout;
  final ValueChanged<String>? onQuery;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onPoiOpened;
  final ValueChanged<PoiRecommendation>? onPoiSelected;
  final int? maxSections;
  final bool showStatus, editorial, showSectionTitles;

  @override
  State<RecommendationBlock> createState() => _RecommendationBlockState();
}

class _RecommendationBlockState extends State<RecommendationBlock> {
  late RecommendationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = _create()..load();
  }

  @override
  void didUpdateWidget(covariant RecommendationBlock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.surface != widget.surface ||
        oldWidget.buildingId != widget.buildingId ||
        oldWidget.floorId != widget.floorId ||
        oldWidget.poiId != widget.poiId) {
      _controller.dispose();
      _controller = _create()..load();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  RecommendationController _create() => RecommendationController(
    source: widget.source ?? AppDependencies.recommendations,
    surface: widget.surface,
    buildingId: widget.buildingId,
    floorId: widget.floorId,
    poiId: widget.poiId,
    limit: widget.limit,
  );

  void _openPoi(PoiRecommendation item, RecommendationSectionKind kind) {
    widget.onPoiOpened?.call();
    if (widget.onPoiSelected case final select?) {
      select(item);
      return;
    }
    unawaited(
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => VisitorPoiDetailPage(
            poi: item.toVisitorPoi(),
            imageUrl: item.logoUrl,
            building: widget.building,
            viewSource: ViewSource.recommendation,
          ),
        ),
      ),
    );
  }

  void _openEvent(EventRecommendation event) {
    unawaited(
      showWayFloGlassSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (context) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                event.name,
                style: WayFloTypography.headline.copyWith(
                  color: WfDashColors.text,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                event.subtitle,
                style: WayFloTypography.body.copyWith(
                  color: WfDashColors.primary,
                ),
              ),
              if (event.description.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  event.description,
                  style: WayFloTypography.body.copyWith(
                    color: WfDashColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        var sections = [
          for (final section in _controller.data.sections)
            if (widget.kinds == null || widget.kinds!.contains(section.kind))
              section,
        ];
        if (widget.maxSections != null &&
            sections.length > widget.maxSections!) {
          sections = sections.sublist(0, widget.maxSections!);
        }
        if (sections.isEmpty) {
          if (!widget.showStatus) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_controller.status == RecommendationStatus.loading)
                  const WayFloLoading(label: 'Đang tải gợi ý…')
                else ...[
                  Text(
                    _controller.status == RecommendationStatus.failed
                        ? 'Chưa tải được gợi ý. Vui lòng thử lại.'
                        : 'Chưa có gợi ý phù hợp lúc này.',
                    textAlign: TextAlign.center,
                  ),
                  TextButton.icon(
                    onPressed: _controller.load,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Tải lại gợi ý'),
                  ),
                ],
              ],
            ),
          );
        }
        return Padding(
          padding: widget.padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final section in sections) ...[
                if (widget.showSectionTitles)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      section.title,
                      style: WayFloTypography.headline,
                    ),
                  ),
                _content(context, section),
                const SizedBox(height: 14),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _content(BuildContext context, RecommendationSection section) {
    switch (section.kind) {
      case RecommendationSectionKind.trendingQueries:
        return Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final query in section.queries)
              ActionChip(
                label: Text(query),
                avatar: const Icon(Icons.trending_up_rounded, size: 16),
                onPressed: widget.onQuery == null
                    ? null
                    : () => widget.onQuery!(query),
              ),
          ],
        );
      case RecommendationSectionKind.eventsLive:
        return _strip(context, [
          for (final item in section.items)
            if (item is EventRecommendation)
              _EventCard(event: item, onTap: () => _openEvent(item)),
        ]);
      case RecommendationSectionKind.recentVisits:
        return _tiles(section, RecommendationSectionKind.recentVisits);
      case RecommendationSectionKind.forYou:
      case RecommendationSectionKind.popular:
        if (widget.layout == RecommendationLayout.list) {
          return _tiles(section, section.kind);
        }
        if (widget.layout == RecommendationLayout.photoStrip) {
          return SizedBox(
            height: 168,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: section.items.whereType<PoiRecommendation>().length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final poi = section.items
                    .whereType<PoiRecommendation>()
                    .elementAt(index);
                return _PhotoPoiCard(
                  poi: poi,
                  onTap: () => _openPoi(poi, section.kind),
                );
              },
            ),
          );
        }
        return _strip(context, [
          for (final item in section.items)
            if (item is PoiRecommendation)
              _PoiCard(poi: item, onTap: () => _openPoi(item, section.kind)),
        ]);
    }
  }

  Widget _tiles(RecommendationSection section, RecommendationSectionKind kind) {
    return Column(
      children: [
        for (final item in section.items)
          if (item is PoiRecommendation)
            if (widget.editorial)
              VisitorEditorialCard(
                title: item.name,
                imageUrl: item.logoUrl,
                location: item.subtitle,
                eyebrow: item.reason,
                onTap: () => _openPoi(item, kind),
              )
            else
              _PoiTile(poi: item, onTap: () => _openPoi(item, kind)),
      ],
    );
  }

  Widget _strip(BuildContext context, List<Widget> children) {
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return SizedBox(
      height: 112 + (scale - 1).clamp(0.0, 1.0) * 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: children.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, index) => children[index],
      ),
    );
  }
}

class _OpenBadge extends StatelessWidget {
  const _OpenBadge({required this.open});

  final bool open;

  @override
  Widget build(BuildContext context) {
    final color = open ? WfDashColors.success : WfDashColors.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(
          DashVisitorScope.radius(context, 8),
        ),
      ),
      child: Text(
        open ? 'Đang mở' : 'Đã đóng',
        style: WayFloTypography.caption.copyWith(color: color),
      ),
    );
  }
}

class _Reason extends StatelessWidget {
  const _Reason(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(
            Icons.auto_awesome_rounded,
            size: 13,
            color: WfDashColors.primary,
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: WayFloTypography.caption.copyWith(
              color: WfDashColors.primary,
            ),
          ),
        ),
      ],
    );
  }
}

class _PhotoPoiCard extends StatelessWidget {
  const _PhotoPoiCard({required this.poi, required this.onTap});

  final PoiRecommendation poi;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 160,
    child: Material(
      color: WayFloTokens.selectedFill,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (poi.logoUrl != null && poi.logoUrl!.isNotEmpty)
              WayFloNetworkImage(
                poi.logoUrl!,
                isLogo: true,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Center(
                  child: Icon(
                    Icons.storefront_outlined,
                    size: 40,
                    color: WayFloTokens.lightAccent,
                  ),
                ),
              )
            else
              const Center(
                child: Icon(
                  Icons.storefront_outlined,
                  size: 40,
                  color: WayFloTokens.lightAccent,
                ),
              ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [WayFloTokens.transparent, WayFloTokens.mediaScrim],
                  stops: [0.4, 1],
                ),
              ),
            ),
            Positioned(
              left: 10,
              right: 10,
              bottom: 10,
              child: Column(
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
                  if (poi.reason != null)
                    Text(
                      '✦ ${poi.reason}',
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
}

class _PoiCard extends StatelessWidget {
  const _PoiCard({required this.poi, required this.onTap});

  final PoiRecommendation poi;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 236,
      child: Material(
        color: WayFloTokens.bgPrimary,
        borderRadius: BorderRadius.circular(
          DashVisitorScope.radius(context, 16),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(
            DashVisitorScope.radius(context, 16),
          ),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(WfDashSpace.cardPadding),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(
                DashVisitorScope.radius(context, 16),
              ),
              border: Border.all(color: WfDashColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        poi.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: WayFloTypography.button.copyWith(
                          color: WfDashColors.text,
                        ),
                      ),
                    ),
                    if (poi.openNow != null) ...[
                      const SizedBox(width: 6),
                      _OpenBadge(open: poi.openNow!),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  poi.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WayFloTypography.caption.copyWith(
                    color: WfDashColors.textSecondary,
                  ),
                ),
                const Spacer(),
                if (poi.reason != null) _Reason(poi.reason!),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PoiTile extends StatelessWidget {
  const _PoiTile({required this.poi, required this.onTap});

  final PoiRecommendation poi;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ReferenceDestinationCard(
      title: poi.name,
      subtitle: poi.subtitle,
      onTap: onTap,
      imageUrl: poi.logoUrl,
      isLogo: true,
      open: poi.openNow,
      reason: poi.reason,
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event, required this.onTap});

  final EventRecommendation event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 236,
      child: Material(
        color: WfDashColors.tint50,
        borderRadius: BorderRadius.circular(
          DashVisitorScope.radius(context, 16),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(
            DashVisitorScope.radius(context, 16),
          ),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(WfDashSpace.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.bolt_rounded,
                  color: WfDashSemantic.warningText,
                  size: 20,
                ),
                const SizedBox(height: 4),
                Text(
                  event.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: WayFloTypography.button.copyWith(
                    color: WfDashColors.text,
                  ),
                ),
                const Spacer(),
                Text(
                  event.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WayFloTypography.caption.copyWith(
                    color: WfDashColors.primary,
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
