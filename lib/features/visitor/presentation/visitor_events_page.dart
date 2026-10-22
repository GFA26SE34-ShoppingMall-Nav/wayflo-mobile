import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_event_source.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_poi_source.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'visitor_poi_detail_page.dart';
import 'visitor_event_building_page.dart';
export 'package:wayflo_mobile/features/visitor/data/visitor_event.dart';
import 'visitor_widgets.dart';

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
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: WfDashColors.cardBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => DashVisitorTheme(
      modern: true,
      background: 'soft-waves-portrait.png',
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppImageThumbnail(
                        url: event.bannerUrl,
                        width: double.infinity,
                        height: ((MediaQuery.sizeOf(context).width - 40) * .625)
                            .clamp(160, 280),
                        radius: 20,
                        icon: event.icon,
                      ),
                      const SizedBox(height: 12),
                      DiscoveryNotice(
                        event.id == null
                            ? 'Dữ liệu xem trước'
                            : 'Thông tin từ tòa nhà',
                      ),
                      const SizedBox(height: 16),
                      Text(event.title, style: WfDashType.pageTitle),
                      const SizedBox(height: 16),
                      Text(
                        event.building,
                        style: const WfDashTextStyle.button(),
                      ),
                      const SizedBox(height: 8),
                      Text(event.location),
                      const SizedBox(height: 8),
                      Text(
                        event.schedule,
                        style: const WfDashTextStyle.body(
                          color: WfDashColors.primary,
                        ),
                      ),
                      const Divider(height: 32),
                      Text(
                        event.description,
                        style: const WfDashTextStyle.body(
                          color: WfDashColors.textSecondary,
                        ),
                      ),
                      if (event.buildingId?.isNotEmpty == true &&
                          event.poiId?.isNotEmpty == true) ...[
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.place_outlined),
                          label: const Text('Xem địa điểm tổ chức'),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => VisitorEventPoiPage(event: event),
                            ),
                          ),
                        ),
                      ],
                      if (event.buildingId?.isNotEmpty == true &&
                          event.poiId?.isNotEmpty != true) ...[
                        const SizedBox(height: 16),
                        const Text(
                          'Sự kiện chưa có địa điểm cụ thể trên bản đồ.',
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.apartment_outlined),
                          label: const Text('Xem bản đồ tòa nhà'),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => VisitorEventBuildingPage(
                                buildingId: event.buildingId!,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Đóng'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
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
      return DashVisitorScaffold(
        modern: true,
        background: 'soft-waves-portrait.png',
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
      );
    },
  );
}

class _VisitorEventsPageState extends State<VisitorEventsPage> {
  int _filter = 0;
  String _query = '';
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
      return DashVisitorScaffold(
        modern: true,
        background: 'soft-waves-portrait.png',
        backgroundColor: WfDashColors.background,
        appBar: AppBar(
          title: const Text('Sự kiện'),
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_isLive && _error != null) {
      return DashVisitorScaffold(
        modern: true,
        background: 'soft-waves-portrait.png',
        backgroundColor: WfDashColors.background,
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
      );
    }

    final rawList = _isLive
        ? (_loadedEvents ?? const <VisitorEvent>[])
        : widget.events;
    final events = rawList
        .where(
          (event) =>
              _filter == 0 ||
              (_filter == 1 ? event.isOngoing : !event.isOngoing),
        )
        .where(
          (event) => normalizeEventQuery(
            '${event.title} ${event.building} ${event.location}',
          ).contains(normalizeEventQuery(_query)),
        )
        .toList();

    return DashVisitorTheme(
      modern: true,
      background: 'soft-waves-portrait.png',
      child: DashVisitorScaffold(
        modern: true,
        background: 'soft-waves-portrait.png',
        backgroundColor: WfDashColors.background,
        appBar: AppBar(
          title: const Text('Sự kiện'),
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
        ),
        body: DiscoveryBackdrop(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              if (widget.buildings.length == 1) ...[
                Text(
                  widget.buildings.single.name,
                  style: const WfDashTextStyle.body(
                    color: WfDashColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
              ],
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
              if (_isLive) ...[
                if (_warning != null) DiscoveryNotice(_warning!),
              ],
              if (!_isLive) ...[
                const DiscoveryNotice('Chưa có nguồn dữ liệu sự kiện.'),
                const SizedBox(height: 16),
              ],
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .65),
                  border: Border.all(color: const Color(0xFFD6E4FA)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    for (final (index, label) in [
                      'Tất cả',
                      'Đang diễn ra',
                      'Sắp diễn ra',
                    ].indexed)
                      Expanded(
                        child: TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(0, 46),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 12,
                            ),
                            backgroundColor: _filter == index
                                ? WfDashColors.primary
                                : Colors.transparent,
                            foregroundColor: _filter == index
                                ? Colors.white
                                : const Color(0xFF102044),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11),
                            ),
                          ),
                          child: Text(
                            label,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 13),
                          ),
                          onPressed: () => setState(() => _filter = index),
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
      ),
    );
  }
}

class _EventListingCard extends StatelessWidget {
  const _EventListingCard({required this.event});
  final VisitorEvent event;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDCE7F8)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A254678),
            blurRadius: 14,
            offset: Offset(0, 4),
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
              AspectRatio(
                aspectRatio: 2.25,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (event.bannerUrl?.isNotEmpty == true)
                      Image.network(
                        event.bannerUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _fallback(),
                      )
                    else
                      _fallback(),
                    if (event.startTime != null)
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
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
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.circle,
                          size: 7,
                          color: WfDashColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          event.isOngoing ? 'Đang diễn ra' : 'Sắp diễn ra',
                          style: const TextStyle(
                            fontSize: 12,
                            color: WfDashColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            event.title,
                            style: const WfDashTextStyle.cardTitle(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.chevron_right_rounded, size: 22),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _detail(Icons.location_on_outlined, event.building),
                    const SizedBox(height: 6),
                    _detail(Icons.calendar_today_outlined, event.schedule),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _fallback() => ColoredBox(
    color: const Color(0xFFEAF3FF),
    child: Icon(event.icon, size: 40, color: WfDashColors.primary),
  );

  Widget _detail(IconData icon, String text) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 16, color: WfDashColors.textSecondary),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          text,
          style: const WfDashTextStyle.caption(
            color: WfDashColors.textSecondary,
          ),
        ),
      ),
    ],
  );
}
