import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_event_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_events_page.dart';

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
          Row(
            children: [
              const Expanded(
                child: Text('Sự kiện', style: MapText.cardTitle()),
              ),
              if (_events.isNotEmpty)
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => VisitorEventsPage(
                        buildings: [widget.building],
                        source: _source,
                        live: true,
                      ),
                    ),
                  ),
                  child: const Text('Xem tất cả'),
                ),
            ],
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
          if (_events.isNotEmpty)
            LayoutBuilder(
              builder: (context, constraints) {
                final width = _events.length == 1
                    ? constraints.maxWidth.clamp(0.0, 340.0)
                    : (constraints.maxWidth * .83).clamp(0.0, 320.0);
                // Reserve two title/date lines at the user's actual text scale.
                final scale = MediaQuery.textScalerOf(context);
                final height =
                    224 + (scale.scale(16) - 16).clamp(0.0, 32.0) * 3;
                return SizedBox(
                  height: height,
                  child: ListView.separated(
                    key: const ValueKey('building-events-carousel'),
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(top: 8, bottom: 8),
                    itemCount: _events.take(2).length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, index) => SizedBox(
                      width: width,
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

  Widget _eventCard(VisitorEvent event) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFDCE7F8)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x08254678),
          blurRadius: 12,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => showVisitorEventDetails(context, event),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 108,
              child: Stack(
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
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${event.startTime!.day}',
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
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const MapText.cardTitle(),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        const Icon(
                          Icons.circle,
                          size: 6,
                          color: WfDashColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            event.isOngoing ? 'Đang diễn ra' : 'Sắp diễn ra',
                            style: const TextStyle(
                              fontSize: 13,
                              color: WfDashColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _placeholder() => const ColoredBox(
    color: Color(0xFFEAF3FF),
    child: Icon(Icons.event_outlined, color: WfDashColors.primary),
  );
}
