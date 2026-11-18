import 'package:wayflo_mobile/core/widgets/wayflo_network_image.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:flutter/material.dart';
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

class _BuildingEventsSectionState extends State<BuildingEventsSection>
    with AutomaticKeepAliveClientMixin {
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

  // These few async sections belong to the open detail session. Recreating
  // them as sliver children scroll away restarts loading and changes geometry.
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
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
          if (_loading) ...[
            const SizedBox(height: 12),
            const WayFloLoading(label: 'Đang tải sự kiện…'),
          ],
          if (_failed) ...[
            const Text(
              'Chưa tải được sự kiện.',
              style: WayFloTypography.caption,
            ),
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
                  height: BuildingContentShelf.immersiveHeight,
                  child: ListView.separated(
                    key: const ValueKey('building-events-carousel'),
                    scrollDirection: Axis.horizontal,
                    itemCount: _events.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: BuildingContentShelf.gap),
                    itemBuilder: (context, index) => SizedBox(
                      width: BuildingContentShelf.immersiveWidth(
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
            const Divider(height: 1, color: WayFloTokens.borderSubtle),
          ],
        ],
      ),
    );
  }

  Widget _eventCard(VisitorEvent event) => Material(
    color: WayFloTokens.transparent,
    borderRadius: BorderRadius.circular(16),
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
              errorBuilder: (_, _, _) => _placeholder(),
            )
          else
            _placeholder(),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [WayFloTokens.transparent, WayFloTokens.mediaScrim],
                stops: [.25, 1],
              ),
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: WayFloTypography.headline.copyWith(
                    color: WayFloTokens.bgPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _placeholder() => const ColoredBox(
    color: WayFloTokens.bgTint,
    child: Icon(Icons.event_outlined, color: WfDashColors.primary),
  );
}
