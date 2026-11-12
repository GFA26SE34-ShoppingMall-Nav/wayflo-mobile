import 'package:wayflo_mobile/features/personalization/data/models/poi_category_model.dart';
import 'package:wayflo_mobile/features/search/presentation/search_discovery_ui.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import 'visitor_editorial_ui.dart';
import 'visitor_event_ui.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_event_source.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_poi_source.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'visitor_poi_detail_page.dart';
export 'package:wayflo_mobile/features/visitor/data/visitor_event.dart';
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
      return VisitorEventScaffold(
        title: 'Địa điểm tổ chức',
        body: Center(
          child: snapshot.hasError
              ? VisitorEventState(
                  title: 'Chưa tải được địa điểm',
                  message:
                      'Địa điểm có thể đã thay đổi hoặc không còn được hiển thị.',
                  onRetry: () => setState(() => _poi = _read()),
                )
              : const WayFloLoading(label: 'Đang tải địa điểm…'),
        ),
      );
    },
  );
}

class _VisitorEventsPageState extends State<VisitorEventsPage> {
  int _filter = 0;
  String _query = '';
  String? _type;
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
          if (!feed.events.any((event) => event.type == _type)) {
            _type = null;
          }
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

  Future<void> _openEventTypes() async {
    FocusScope.of(context).unfocus();
    final categories = [
      for (final type in const [
        'ENTERTAINMENT',
        'SALE',
        'EXHIBITION',
        'WORKSHOP',
        'STORE_OPENING',
        'COMMUNITY',
      ])
        PoiCategoryModel(categoryId: type, name: _eventTypeLabel(type)),
    ];
    final result = await showModalBottomSheet<SearchCategorySelection>(
      context: context,
      isScrollControlled: true,
      sheetAnimationStyle: wayFloSheetAnimationStyle(context),
      backgroundColor: WayFloTokens.mapCanvas,
      shape: const RoundedRectangleBorder(
        borderRadius: WayFloTokens.radiusSheet,
      ),
      builder: (_) => DashVisitorTheme(
        child: Material(
          type: MaterialType.transparency,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .72,
            ),
            child: SearchCategorySheet(
              categories: categories,
              selectedId: _type,
              allLabel: 'Mọi loại',
              iconForCategory: (category) =>
                  _eventTypeIcon(category.categoryId),
              loader: () async => categories,
            ),
          ),
        ),
      ),
    );
    if (mounted && result != null) {
      setState(() => _type = result.category?.categoryId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rawList = _isLive
        ? (_loadedEvents ?? const <VisitorEvent>[])
        : widget.events;
    final query = normalizeEventQuery(_query);
    final events = rawList
        .where(
          (event) =>
              (_type == null || event.type == _type) &&
              (_filter == 0 ||
                  (_filter == 1 ? event.isOngoing : !event.isOngoing)),
        )
        .where(
          (event) => normalizeEventQuery(
            '${event.title} ${event.building} ${event.location}',
          ).contains(query),
        )
        .toList();

    return VisitorEventScaffold(
      title: 'Sự kiện',
      largeTitle: true,
      body: _loading
          ? const WayFloLoading(
              key: ValueKey('visitor-events-loading'),
              label: 'Đang tải sự kiện…',
            )
          : _error != null
          ? Center(
              child: VisitorEventState(
                title: 'Chưa tải được sự kiện',
                message: _error!,
                onRetry: _load,
              ),
            )
          : WayFloRefreshIndicator(
              onRefresh: _isLive ? _load : () async {},
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          WayFloSearchField(
                            hint: 'Tìm sự kiện...',
                            pill: true,
                            floating: true,
                            onChanged: (value) =>
                                setState(() => _query = value),
                          ),
                          const SizedBox(height: WayFloTokens.space16),
                          const Text(
                            'Tìm theo',
                            style: WayFloTypography.headline,
                          ),
                          const SizedBox(height: WayFloTokens.space12),
                          WayFloSegmentedControl<int>(
                            segments: const {
                              0: 'Tất cả',
                              1: 'Đang diễn ra',
                              2: 'Sắp diễn ra',
                            },
                            selected: _filter,
                            onSelectionChanged: (value) =>
                                setState(() => _filter = value),
                          ),
                          const SizedBox(height: WayFloTokens.space24),
                          const Divider(
                            color: WayFloTokens.borderSubtle,
                            height: 1,
                          ),
                          const SizedBox(height: WayFloTokens.space16),
                          const Text(
                            'Khám phá nhanh',
                            style: WayFloTypography.headline,
                          ),
                          const SizedBox(height: WayFloTokens.space12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final type in const [
                                'ENTERTAINMENT',
                                'SALE',
                                'EXHIBITION',
                              ])
                                Expanded(
                                  child: SearchCategoryShortcut(
                                    label: _eventTypeLabel(type),
                                    icon: _eventTypeIcon(type),
                                    selected: _type == type,
                                    onTap: () => setState(() => _type = type),
                                  ),
                                ),
                              Expanded(
                                child: SearchCategoryShortcut(
                                  label: 'Mọi loại',
                                  icon: Icons.grid_view_rounded,
                                  selected:
                                      _type != null &&
                                      !const [
                                        'ENTERTAINMENT',
                                        'SALE',
                                        'EXHIBITION',
                                      ].contains(_type),
                                  onTap: _openEventTypes,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: WayFloTokens.space16),
                          Text(
                            '${events.length} sự kiện',
                            style: WayFloTypography.subheadline,
                          ),
                          if (_warning != null) DiscoveryNotice(_warning!),
                          if (!_isLive && rawList.isEmpty)
                            const DiscoveryNotice(
                              'Chưa có nguồn dữ liệu sự kiện.',
                            ),
                          const SizedBox(height: WayFloTokens.space16),
                        ],
                      ),
                    ),
                  ),
                  if (events.isEmpty)
                    const SliverToBoxAdapter(
                      child: Center(
                        child: VisitorEventState(
                          title: 'Chưa có sự kiện',
                          message: 'Hãy chọn bộ lọc khác để khám phá thêm.',
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        0,
                        16,
                        24 + MediaQuery.paddingOf(context).bottom,
                      ),
                      sliver: SliverList.builder(
                        itemCount: events.length,
                        itemBuilder: (context, index) =>
                            _EventListingCard(event: events[index]),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

String _eventTypeLabel(String type) => switch (type) {
  'ENTERTAINMENT' => 'Giải trí',
  'SALE' => 'Khuyến mãi',
  'EXHIBITION' => 'Triển lãm',
  'WORKSHOP' => 'Workshop',
  'STORE_OPENING' => 'Khai trương',
  'COMMUNITY' => 'Cộng đồng',
  _ => type,
};

IconData _eventTypeIcon(String? type) => switch (type) {
  'ENTERTAINMENT' => Icons.confirmation_number_outlined,
  'SALE' => Icons.local_offer_outlined,
  'EXHIBITION' => Icons.image_outlined,
  'WORKSHOP' => Icons.palette_outlined,
  'STORE_OPENING' => Icons.storefront_outlined,
  'COMMUNITY' => Icons.groups_outlined,
  _ => Icons.grid_view_rounded,
};

class _EventListingCard extends StatelessWidget {
  const _EventListingCard({required this.event});
  final VisitorEvent event;

  @override
  Widget build(BuildContext context) => VisitorEditorialCard(
    title: event.title,
    eventFeed: true,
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
