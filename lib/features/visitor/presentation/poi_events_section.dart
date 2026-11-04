import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_event_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_events_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_widgets.dart';

class PoiEventsSection extends StatefulWidget {
  const PoiEventsSection({
    super.key,
    required this.building,
    required this.poiId,
    this.loader,
  });

  final BuildingModel building;
  final String poiId;
  final Future<List<VisitorEvent>> Function()? loader;

  @override
  State<PoiEventsSection> createState() => _PoiEventsSectionState();
}

class _PoiEventsSectionState extends State<PoiEventsSection> {
  late Future<List<VisitorEvent>> _feed = _load();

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
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(height: 32, color: Color(0xFFD9E2F6)),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Sự kiện tại địa điểm',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF17245C),
                  ),
                ),
              ),
              if (events.length > 2)
                TextButton(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => _PoiEventListPage(events: events),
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
                Icon(Icons.event_outlined, color: Color(0xFF0875FF)),
                SizedBox(width: 12),
                Text(
                  'Chưa có sự kiện',
                  style: TextStyle(color: Color(0xFF64708C)),
                ),
              ],
            )
          else if (snapshot.hasData)
            SizedBox(
              height: 168,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: events.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, index) => SizedBox(
                  width: 172,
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
            const LinearProgressIndicator(),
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
    color: const Color(0xFFE6ECF4),
    borderRadius: BorderRadius.circular(18),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => showVisitorEventDetails(context, event),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (event.bannerUrl?.isNotEmpty == true)
            Image.network(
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
                colors: [Colors.transparent, Color(0xD9000000)],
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
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                '▦ Sự kiện',
                style: TextStyle(
                  color: Color(0xFF075FFF),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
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
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.schedule_outlined,
                      color: Colors.white,
                      size: 14,
                    ),
                    SizedBox(width: 4),
                    const Flexible(
                      child: Text(
                        'Xem chi tiết',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white, fontSize: 12),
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

class _PoiEventListPage extends StatelessWidget {
  const _PoiEventListPage({required this.events});
  final List<VisitorEvent> events;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Sự kiện tại địa điểm')),
    body: ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: events.length,
      itemBuilder: (context, index) {
        final event = events[index];
        return VisitorPlaceTile(
          title: event.title,
          subtitle: event.schedule,
          icon: Icons.event_outlined,
          imageUrl: event.bannerUrl,
          onTap: () => showVisitorEventDetails(context, event),
        );
      },
    ),
  );
}
