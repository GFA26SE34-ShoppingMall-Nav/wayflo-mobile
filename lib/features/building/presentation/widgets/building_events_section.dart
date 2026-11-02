import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_event_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_events_page.dart';
import 'building_content_shelf.dart';

/// Building-scoped preview; never substitutes demo events for API failures.
class BuildingEventsSection extends StatefulWidget {
  const BuildingEventsSection({
    super.key,
    required this.building,
    this.source,
    this.onLoadSettled,
  });
  final BuildingModel building;
  final VisitorEventSource? source;
  final VoidCallback? onLoadSettled;

  @override
  State<BuildingEventsSection> createState() => _BuildingEventsSectionState();
}

class _BuildingEventsSectionState extends State<BuildingEventsSection> {
  List<VisitorEvent> _events = [];
  bool _loading = true;
  bool _failed = false;
  late final VisitorEventSource _source =
      widget.source ?? ApiVisitorEventSource(AppDependencies.dioClient.dio);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final feed = await loadVisitorEventFeed(_source, [widget.building]);
      if (!mounted) return;
      setState(() {
        _events = feed.events;
        _failed = feed.failedBuildings.isNotEmpty;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) {
        setState(() => _loading = false);
        widget.onLoadSettled?.call();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loading && !_failed && _events.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BuildingShelfHeader(
            title: 'Sự kiện sắp tới',
            onViewAll: _events.isEmpty
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => VisitorEventsPage(
                        buildings: [widget.building],
                        source: _source,
                        live: true,
                      ),
                    ),
                  ),
          ),
          if (_loading)
            const Text('Đang tải sự kiện…', style: MapText.caption()),
          if (_failed) ...[
            const Text('Chưa tải được sự kiện.', style: MapText.caption()),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: _load,
                child: const Text('Tải lại sự kiện'),
              ),
            ),
          ],
          if (_events.isNotEmpty) const SizedBox(height: 12),
          if (_events.isNotEmpty)
            LayoutBuilder(
              builder: (context, constraints) {
                return SizedBox(
                  height: BuildingContentShelf.height(context),
                  child: ListView.separated(
                    key: const ValueKey('building-events-carousel'),
                    scrollDirection: Axis.horizontal,
                    itemCount: _events.take(2).length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: BuildingContentShelf.gap),
                    itemBuilder: (context, index) => SizedBox(
                      width: BuildingContentShelf.cardWidth(
                        constraints.maxWidth,
                      ),
                      child: _eventCard(_events[index]),
                    ),
                  ),
                );
              },
            ),
          if (_events.isNotEmpty) ...[
            const SizedBox(height: 18),
            const Divider(height: 1),
          ],
        ],
      ),
    );
  }

  Widget _eventCard(VisitorEvent event) => BuildingShelfCard(
    onTap: () => showVisitorEventDetails(context, event),
    media: Stack(
      fit: StackFit.expand,
      children: [
        if (event.bannerUrl?.isNotEmpty == true)
          Image.network(
            event.bannerUrl!,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _placeholder(),
          )
        else
          _placeholder(),
        if (event.startTime != null)
          Positioned(
            top: 10,
            left: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    event.startTime!.day.toString().padLeft(2, '0'),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'TH${event.startTime!.month.toString().padLeft(2, '0')}',
                    style: const TextStyle(fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
    content: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          event.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const MapText.cardTitle(),
        ),
        const SizedBox(height: 7),
        if (event.location.trim().isNotEmpty)
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 17,
                color: WfDashColors.textSecondary,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  event.location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const MapText.caption(
                    color: WfDashColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        const Spacer(),
        Row(
          children: [
            const Icon(Icons.circle, size: 7, color: WfDashColors.primary),
            const SizedBox(width: 6),
            Text(
              event.isOngoing ? 'Đang diễn ra' : 'Sắp diễn ra',
              style: const MapText.caption(color: WfDashColors.primary),
            ),
          ],
        ),
        if (event.schedule.trim().isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.schedule_outlined,
                size: 17,
                color: WfDashColors.textSecondary,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  event.schedule,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const MapText.caption(
                    color: WfDashColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    ),
  );

  Widget _placeholder() => const ColoredBox(
    color: Color(0xFFEAF3FF),
    child: Icon(Icons.event_outlined, color: WfDashColors.primary),
  );
}
