import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_models.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_source.dart';
import 'package:wayflo_mobile/features/recommendation/presentation/recommendation_controller.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';

enum RecommendationLayout { strip, list }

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
    this.maxSections,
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
  final int? maxSections;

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
    attribution: AppDependencies.recommendationAttribution,
  );

  void _openPoi(PoiRecommendation item, RecommendationSectionKind kind) {
    _controller.pick(item, kind);
    widget.onPoiOpened?.call();
    unawaited(
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => VisitorPoiDetailPage(
            poi: item.toVisitorPoi(),
            building: widget.building,
          ),
        ),
      ),
    );
  }

  void _openEvent(EventRecommendation event) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (context) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                event.name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                event.subtitle,
                style: const TextStyle(color: AppColors.primary),
              ),
              if (event.description.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  event.description,
                  style: const TextStyle(
                    height: 1.5,
                    color: AppColors.textSecondary,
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
        if (widget.maxSections != null && sections.length > widget.maxSections!) {
          sections = sections.sublist(0, widget.maxSections!);
        }
        if (sections.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: widget.padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final section in sections) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    section.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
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
        return _strip(context, [
          for (final item in section.items)
            if (item is PoiRecommendation)
              _PoiCard(
                poi: item,
                onTap: () => _openPoi(item, section.kind),
              ),
        ]);
    }
  }

  Widget _tiles(RecommendationSection section, RecommendationSectionKind kind) {
    return Column(
      children: [
        for (final item in section.items)
          if (item is PoiRecommendation)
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
    final color = open ? AppColors.success : AppColors.textMuted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        open ? 'Đang mở' : 'Đã đóng',
        style: TextStyle(
          color: color,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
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
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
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
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: AppColors.textPrimary,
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
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const Icon(Icons.storefront_rounded, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        poi.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        poi.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (poi.reason != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: _Reason(poi.reason!),
                        ),
                    ],
                  ),
                ),
                if (poi.openNow != null) ...[
                  const SizedBox(width: 8),
                  _OpenBadge(open: poi.openNow!),
                ],
              ],
            ),
          ),
        ),
      ),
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
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.bolt_rounded, color: AppColors.warning, size: 20),
                const SizedBox(height: 4),
                Text(
                  event.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Spacer(),
                Text(
                  event.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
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
