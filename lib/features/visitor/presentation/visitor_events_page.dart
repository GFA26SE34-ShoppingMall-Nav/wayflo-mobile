import 'visitor_editorial_ui.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_sky_background.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/app_filter_chip.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_event_source.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_poi_source.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'visitor_poi_detail_page.dart';
export 'package:wayflo_mobile/features/visitor/data/visitor_event.dart';
import 'visitor_widgets.dart';
import 'visitor_event_details_page.dart';

/// Fixture data kept for widget tests and design previews only.
/// Production call sites must opt in explicitly; the runtime default is empty.
const visitorDemoEvents = [
  VisitorEvent(
    title: 'Cuối tuần âm nhạc',
    building: 'Vincom Mega Mall Grand Park',
    location: 'Sân khấu tại sảnh trung tâm',
    schedule: '19:00 – 21:00 · Lịch minh họa',
    description:
        'Một buổi giao lưu âm nhạc và trải nghiệm không gian cuối tuần. Nội dung này chỉ dùng để minh họa giao diện, không phải thông báo từ tòa nhà.',
    isOngoing: true,
    icon: Icons.music_note_rounded,
  ),
  VisitorEvent(
    title: 'Workshop sáng tạo',
    building: 'Vincom Center Đồng Khởi',
    location: 'Khu vực trải nghiệm',
    schedule: '14:00 – 16:00 · Lịch minh họa',
    description:
        'Khám phá hoạt động thủ công dành cho gia đình. Thời gian, địa điểm và chương trình sẽ được cập nhật từ API sự kiện trong phiên bản tiếp theo.',
    isOngoing: false,
    icon: Icons.palette_outlined,
  ),
  VisitorEvent(
    title: 'Ngày hội khám phá',
    building: 'Crescent Mall',
    location: 'Sảnh sự kiện',
    schedule: '10:00 – 18:00 · Lịch minh họa',
    description:
        'Trải nghiệm những hoạt động khám phá tại tòa nhà. Đây là dữ liệu mẫu, chưa hỗ trợ đăng ký hoặc nhận thông báo sự kiện thật.',
    isOngoing: false,
    icon: Icons.celebration_outlined,
  ),
];

class VisitorEventsPage extends StatefulWidget {
  const VisitorEventsPage({
    super.key,
    this.events = const [],
    this.buildings = const [],
    this.source,
    this.live = false,
    this.buildingLoader,
  });

  final List<VisitorEvent> events;
  final List<BuildingModel> buildings;
  final VisitorEventSource? source;
  final bool live;
  final Future<List<BuildingModel>> Function()? buildingLoader;

  @override
  State<VisitorEventsPage> createState() => _VisitorEventsPageState();
}

void showVisitorEventDetails(BuildContext context, VisitorEvent event) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => VisitorEventDetailsPage(event: event),
    ),
  );
}

/// Feed POI references do not contain a map space or gallery. Read the allowed
/// scoped POI endpoint instead of guessing coordinates or calling admin events.
class VisitorEventPoiPage extends StatefulWidget {
  const VisitorEventPoiPage({super.key, required this.event, this.source});
  final VisitorEvent event;
  final BuildingPoiSource? source;
  @override
  State<VisitorEventPoiPage> createState() => _VisitorEventPoiPageState();
}

class _VisitorEventPoiPageState extends State<VisitorEventPoiPage> {
  late Future<BuildingPoi> _poi = _read();
  Future<BuildingPoi> _read() =>
      (widget.source ??
              ApiBuildingPoiSource.visitor(AppDependencies.dioClient.dio))
          .detail(widget.event.buildingId!, widget.event.poiId!);
  @override
  Widget build(BuildContext context) => FutureBuilder<BuildingPoi>(
    future: _poi,
    builder: (_, snapshot) {
      final poi = snapshot.data;
      if (poi != null) {
        final detail = VisitorPoi(
          id: poi.id,
          name: poi.name,
          description: poi.description,
          buildingId: widget.event.buildingId,
          buildingName: widget.event.building,
          floorId: poi.floorId,
          spaceId: poi.spaceId,
          placed: poi.placed,
          metadata: poi.metadata,
          openingHours: poi.openingHours,
        );
        return VisitorPoiDetailPage(
          poi: detail,
          detailLoader: (_) async => detail,
        );
      }
      return BuildingSkyBackground(
        child: DashVisitorScaffold(
          modern: true,
          background: null,
          appBar: AppBar(title: const Text('Địa điểm tổ chức')),
          body: Center(
            child: snapshot.hasError
                ? VisitorStateCard(
                    icon: Icons.storefront_outlined,
                    title: 'Chưa tải được địa điểm',
                    message:
                        'Địa điểm có thể đã thay đổi hoặc không còn được hiển thị.',
                    action: 'Thử lại',
                    onAction: () => setState(() => _poi = _read()),
                  )
                : const CircularProgressIndicator(),
          ),
        ),
      );
    },
  );
}

class _VisitorEventsPageState extends State<VisitorEventsPage> {
  int _filter = 0;
  String _query = '';
  String? _buildingId;
  bool _loading = false;
  String? _error;
  List<VisitorEvent>? _loadedEvents;
  String? _warning;

  bool get _isLive =>
      widget.live || widget.source != null || widget.buildings.isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (_isLive) {
      _load();
    }
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
      _warning = null;
    });
    try {
      final src =
          widget.source ?? ApiVisitorEventSource(AppDependencies.dioClient.dio);
      final buildings = widget.buildings.isNotEmpty
          ? widget.buildings
          : await (widget.buildingLoader ??
                AppDependencies.buildingRemoteDataSource.getBuildings)();
      final feed = await loadVisitorEventFeed(src, buildings);
      if (buildings.isNotEmpty &&
          feed.failedBuildings.length ==
              buildings.map((b) => b.id).toSet().length) {
        throw StateError('No building feed could be loaded');
      }
      if (mounted) {
        setState(() {
          _loadedEvents = feed.events;
          _warning = feed.failedBuildings.isEmpty
              ? null
              : 'Chưa tải được sự kiện tại ${feed.failedBuildings.map((b) => b.name).join(', ')}.';
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Không thể tải sự kiện từ tòa nhà';
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLive && _loading) {
      return BuildingSkyBackground(
        child: DashVisitorScaffold(
          modern: true,
          background: null,
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: const Text('Sự kiện'),
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
          ),
          body: const _EventsLoadingSkeleton(),
        ),
      );
    }

    if (_isLive && _error != null) {
      return BuildingSkyBackground(
        child: DashVisitorScaffold(
          modern: true,
          background: null,
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: const Text('Sự kiện'),
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
          ),
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _error!,
                  style: const WfDashTextStyle.body(
                    color: WfDashColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(onPressed: _load, child: const Text('Thử lại')),
              ],
            ),
          ),
        ),
      );
    }

    final rawList = _isLive
        ? (_loadedEvents ?? const <VisitorEvent>[])
        : widget.events;
    final events = rawList
        .where(
          (event) =>
              (_buildingId == null || event.buildingId == _buildingId) &&
              (_filter == 0 ||
                  (_filter == 1 ? event.isOngoing : !event.isOngoing)),
        )
        .where(
          (event) => normalizeEventQuery(
            '${event.title} ${event.building} ${event.location}',
          ).contains(normalizeEventQuery(_query)),
        )
        .toList();

    return BuildingSkyBackground(
      child: DashVisitorScaffold(
        modern: true,
        background: null,
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Sự kiện'),
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            TextField(
              onChanged: (value) => setState(() => _query = value),
              style: WfDashType.body,
              decoration: const InputDecoration(
                hintText: 'Tìm sự kiện…',
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: WfDashColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (_isLive) ...[if (_warning != null) DiscoveryNotice(_warning!)],
            if (!_isLive) ...[
              const DiscoveryNotice('Chưa có nguồn dữ liệu sự kiện.'),
              const SizedBox(height: 16),
            ],
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final (index, label) in [
                    'Tất cả',
                    'Đang diễn ra',
                    'Sắp diễn ra',
                  ].indexed)
                    Padding(
                      padding: EdgeInsets.only(right: index == 2 ? 0 : 8),
                      child: AppFilterChip(
                        label: label,
                        selected: _filter == index,
                        onSelected: (_) => setState(() => _filter = index),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              '${events.length} sự kiện',
              style: const WfDashTextStyle.button(
                color: WfDashColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            if (events.isEmpty)
              const VisitorStateCard(
                icon: Icons.event_outlined,
                title: 'Chưa có sự kiện',
                message: 'Hãy chọn bộ lọc khác để khám phá thêm.',
              ),
            for (final event in events) _EventListingCard(event: event),
          ],
        ),
      ),
    );
  }
}

class _EventListingCard extends StatelessWidget {
  const _EventListingCard({required this.event});
  final VisitorEvent event;

  @override
  Widget build(BuildContext context) => VisitorEditorialCard(
    title: event.title,
    imageUrl: event.bannerUrl,
    location: [
      event.location,
      event.building,
    ].where((s) => s.isNotEmpty).join(' · '),
    schedule: event.schedule,
    eyebrow: event.isOngoing ? 'Đang diễn ra' : 'Sắp diễn ra',
    date: event.startTime,
    onTap: () => showVisitorEventDetails(context, event),
  );
}

class _EventsLoadingSkeleton extends StatelessWidget {
  const _EventsLoadingSkeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Đang tải sự kiện',
    child: ExcludeSemantics(
      child: ListView(
        key: const ValueKey('visitor-events-skeleton'),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          const _EventSkeletonBone(height: 48, radius: 14),
          const SizedBox(height: 12),
          const SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _EventSkeletonBone(width: 76, height: 38, radius: 12),
                SizedBox(width: 8),
                _EventSkeletonBone(width: 112, height: 38, radius: 12),
                SizedBox(width: 8),
                _EventSkeletonBone(width: 104, height: 38, radius: 12),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const _EventSkeletonBone(width: 88, height: 14),
          const SizedBox(height: 12),
          for (var i = 0; i < 3; i++) ...[
            const _EventCardSkeleton(),
            if (i != 2) const SizedBox(height: 14),
          ],
        ],
      ),
    ),
  );
}

class _EventCardSkeleton extends StatelessWidget {
  const _EventCardSkeleton();

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: WfDashColors.cardBorder),
    ),
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _EventSkeletonBone(height: 142, radius: 0),
        Padding(
          padding: EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _EventSkeletonBone(width: 96, height: 11),
              SizedBox(height: 10),
              _EventSkeletonBone(height: 17),
              SizedBox(height: 8),
              FractionallySizedBox(
                widthFactor: .72,
                child: _EventSkeletonBone(height: 12),
              ),
              SizedBox(height: 10),
              FractionallySizedBox(
                widthFactor: .5,
                child: _EventSkeletonBone(height: 12),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _EventSkeletonBone extends StatelessWidget {
  const _EventSkeletonBone({
    this.width = double.infinity,
    required this.height,
    this.radius = 8,
  });

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: const Color(0xFFE8EDF5),
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}
