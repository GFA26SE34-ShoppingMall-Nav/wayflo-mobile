import 'package:wayflo_mobile/core/widgets/wayflo_network_image.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/place_detail_primitives.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_event_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_events_page.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';

class PoiEventsSection extends StatefulWidget {
  const PoiEventsSection({
    super.key,
    required this.building,
    required this.poiId,
    this.loader,
    this.initialFeed,
  });

  final BuildingModel building;
  final String poiId;
  final Future<List<VisitorEvent>> Function()? loader;
  final Future<List<VisitorEvent>>? initialFeed;

  @override
  State<PoiEventsSection> createState() => _PoiEventsSectionState();
}

class _PoiEventsSectionState extends State<PoiEventsSection> {
  late Future<List<VisitorEvent>> _feed = widget.initialFeed ?? _load();

  Future<List<VisitorEvent>> _load() =>
      widget.loader?.call() ??
      ApiVisitorEventSource(
        AppDependencies.dioClient.dio,
      ).live(widget.building, poiId: widget.poiId);

  @override
  void didUpdateWidget(covariant PoiEventsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.poiId != widget.poiId ||
        oldWidget.building.id != widget.building.id ||
        oldWidget.loader != widget.loader) {
      _feed = _load();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<VisitorEvent>>(
    future: _feed,
    builder: (context, snapshot) {
      final events = snapshot.data ?? const <VisitorEvent>[];
      if (snapshot.hasData && events.isEmpty) {
        return const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Divider(height: 32, color: WayFloTokens.borderSubtle),
            PlaceDetailEmptySection(
              title: 'Sự kiện tại địa điểm',
              message: 'Chưa có sự kiện',
            ),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(height: 32, color: WayFloTokens.borderSubtle),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Sự kiện tại địa điểm',
                  style: WayFloTypography.headline,
                ),
              ),
              if (events.length > 2)
                TextButton(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => VisitorEventsPage(events: events),
                    ),
                  ),
                  child: const Text('Xem tất cả'),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (snapshot.hasData && events.isEmpty)
            const Row(
              children: [
                Icon(Icons.event_outlined, color: WayFloTokens.brandBlue),
                SizedBox(width: 12),
                Text(
                  'Chưa có sự kiện',
                  style: TextStyle(color: WayFloTokens.textSecondary),
                ),
              ],
            )
          else if (snapshot.hasData)
            SizedBox(
              height: PoiMediaShelfLayout.cardHeight,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: events.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: PoiMediaShelfLayout.gap),
                itemBuilder: (context, index) => SizedBox(
                  width: PoiMediaShelfLayout.cardWidth,
                  child: _EventCard(event: events[index]),
                ),
              ),
            )
          else if (snapshot.hasError)
            TextButton.icon(
              onPressed: () => setState(() => _feed = _load()),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Chưa tải được sự kiện. Thử lại'),
            )
          else
            const WayFloLoading(label: 'Đang tải sự kiện…'),
        ],
      );
    },
  );
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event});
  final VisitorEvent event;

  @override
  Widget build(BuildContext context) => Material(
    color: WayFloTokens.surfaceBorder,
    borderRadius: PoiMediaShelfLayout.radius,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => showVisitorEventDetails(context, event),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (event.bannerUrl?.isNotEmpty == true)
            WayFloNetworkImage(
              event.bannerUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  const Center(child: Icon(Icons.event_outlined, size: 42)),
            )
          else
            const Center(child: Icon(Icons.event_outlined, size: 42)),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [WayFloTokens.transparent, WayFloTokens.mediaScrim],
                stops: [.35, 1],
              ),
            ),
          ),
          Positioned(
            top: 9,
            left: 9,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: WayFloTokens.bgPrimary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.event_outlined,
                    size: 14,
                    color: WayFloTokens.actionBlue,
                  ),
                  const SizedBox(width: WayFloTokens.space4),
                  Text(
                    'Sự kiện',
                    style: WayFloTypography.caption.copyWith(
                      color: WayFloTokens.actionBlue,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 12,
            right: 10,
            bottom: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  event.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: WayFloTypography.headline.copyWith(
                    color: WayFloTokens.bgPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.schedule_outlined,
                      color: WayFloTokens.bgPrimary,
                      size: 14,
                    ),
                    SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Xem chi tiết',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: WayFloTypography.caption.copyWith(
                          color: WayFloTokens.bgPrimary,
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
  );
}
