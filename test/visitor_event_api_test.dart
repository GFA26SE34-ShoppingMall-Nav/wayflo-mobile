import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'dart:async';

import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_event_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_events_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_poi_source.dart';

const building = BuildingModel(
  id: 'b',
  name: 'Tòa nhà thật',
  address: '',
  latitude: 10,
  longitude: 106,
);

class FakeEvents implements VisitorEventSource {
  bool fail = true;
  @override
  Future<List<VisitorEvent>> live(BuildingModel b) async {
    if (fail) throw const NetworkException();
    return [
      VisitorEvent(
        title: 'Sự kiện từ BE',
        building: b.name,
        location: 'Sảnh',
        schedule: 'Lịch thật',
        description: 'Nội dung thật',
        isOngoing: true,
        icon: Icons.event_outlined,
      ),
    ];
  }
}

class PerBuildingEvents implements VisitorEventSource {
  final calls = <String>[];
  final Set<String> failed = {};
  @override
  Future<List<VisitorEvent>> live(BuildingModel b) async {
    calls.add(b.id);
    if (failed.contains(b.id)) throw const NetworkException();
    return [
      VisitorEvent(
        id: 'e',
        buildingId: b.id,
        title: 'Live ${b.id}',
        building: b.name,
        location: 'Sảnh',
        schedule: 'Lịch thật',
        description: 'Nội dung',
        type: b.id == 'b' ? 'EXHIBITION' : 'WORKSHOP',
        isOngoing: b.id == 'b',
        icon: Icons.event_outlined,
      ),
    ];
  }
}

void main() {
  test(
    'live event preserves published hall venue without inventing a POI',
    () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.resolve(
              Response(
                requestOptions: options,
                data: {
                  'success': true,
                  'data': [
                    {
                      'eventId': 'hall-event',
                      'title': 'Hall event',
                      'status': 'APPROVED',
                      'phase': 'ONGOING',
                      'eventScope': 'BUILDING',
                      'pois': [],
                      'place': {
                        'spaceId': 'hall-space',
                        'floorId': 'floor-2',
                        'floorName': 'L2',
                        'spaceName': 'Atrium',
                      },
                      'startTime': '2026-12-04T00:00:00Z',
                      'endTime': '2026-12-05T00:00:00Z',
                    },
                    {
                      'eventId': 'cancelled',
                      'title': 'Cancelled',
                      'status': 'CANCELLED',
                      'phase': 'ONGOING',
                    },
                  ],
                },
              ),
            );
          },
        ),
      );
      final result = await ApiVisitorEventSource(dio).live(building);
      expect(result, hasLength(1));
      expect(result.single.poiId, isNull);
      expect(result.single.place!.spaceId, 'hall-space');
      expect(result.single.place!.floorId, 'floor-2');
      expect(result.single.location, 'Atrium · L2');
      expect(result.single.place!.toJson()['spaceId'], 'hall-space');
    },
  );

  late Interceptor supplemental;
  setUp(() {
    supplemental = InterceptorsWrapper(
      onRequest: (r, h) => h.resolve(
        Response(requestOptions: r, data: {'success': true, 'data': []}),
      ),
    );
    AppDependencies.dioClient.dio.interceptors.insert(0, supplemental);
  });
  tearDown(
    () => AppDependencies.dioClient.dio.interceptors.remove(supplemental),
  );
  testWidgets('Live events show shared loading while loading', (tester) async {
    final pending = Completer<List<BuildingModel>>();
    await tester.pumpWidget(
      MaterialApp(
        home: VisitorEventsPage(
          live: true,
          source: PerBuildingEvents(),
          buildingLoader: () => pending.future,
        ),
      ),
    );
    await tester.pump();
    expect(
      find.byKey(const ValueKey('visitor-events-loading')),
      findsOneWidget,
    );
    expect(find.byType(WayFloActivityIndicator), findsOneWidget);

    pending.complete(const []);
    await tester.pumpAndSettle();
  });
  testWidgets(
    'Event destination uses visitor scoped POI GET and retains correct building',
    (tester) async {
      final paths = <String>[];
      final dio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (r, h) {
              paths.add(r.path);
              h.resolve(
                Response(
                  requestOptions: r,
                  data: {
                    'success': true,
                    'data': {
                      'poiId': 'p',
                      'poiName': 'Shop thật',
                      'floorId': 'f',
                      'spaceId': 's',
                      'placed': true,
                      'images': ['https://example.com/shop.jpg'],
                    },
                  },
                ),
              );
            },
          ),
        );
      await tester.pumpWidget(
        MaterialApp(
          home: VisitorEventPoiPage(
            event: const VisitorEvent(
              id: 'e',
              buildingId: 'b',
              poiId: 'p',
              title: 'Event',
              building: 'Tòa nhà thật',
              location: 'Shop',
              schedule: '',
              description: '',
              isOngoing: true,
              icon: Icons.event,
            ),
            source: ApiBuildingPoiSource.visitor(dio),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(paths, ['/api/v1/buildings/b/pois/p']);
      final detail = tester.widget<VisitorPoiDetailPage>(
        find.byType(VisitorPoiDetailPage),
      );
      expect(detail.poi.buildingId, 'b');
      expect(detail.poi.spaceId, 's');
      expect(detail.poi.metadata.images, ['https://example.com/shop.jpg']);
    },
  );
  test(
    'Multi-building feed deduplicates buildings, preserves partial success and sorts phase',
    () async {
      final source = PerBuildingEvents()..failed.add('bad');
      BuildingModel b(String id) => BuildingModel(
        id: id,
        name: id,
        address: '',
        latitude: null,
        longitude: null,
      );
      final feed = await loadVisitorEventFeed(source, [
        b('upcoming'),
        building,
        building,
        b('bad'),
      ]);
      expect(source.calls, ['upcoming', 'b', 'bad']);
      expect(feed.events.map((e) => e.title), ['Live b', 'Live upcoming']);
      expect(feed.failedBuildings.single.id, 'bad');
    },
  );
  testWidgets(
    'Live entry loads building context when Home has none; no demo fallback',
    (tester) async {
      final source = PerBuildingEvents();
      await tester.pumpWidget(
        MaterialApp(
          home: VisitorEventsPage(
            live: true,
            source: source,
            buildingLoader: () async => [building],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(source.calls, ['b']);
      expect(find.text('Live b'), findsOneWidget);
      expect(find.text('Cuối tuần âm nhạc'), findsNothing);
      await tester.enterText(find.byType(TextField), 'không có');
      await tester.pumpAndSettle();
      expect(find.text('Chưa có sự kiện'), findsOneWidget);
    },
  );
  testWidgets('Status and category shortcuts combine on the live feed', (
    tester,
  ) async {
    final source = PerBuildingEvents();
    const secondBuilding = BuildingModel(
      id: 'second',
      name: 'Tòa nhà thứ hai',
      address: '',
      latitude: null,
      longitude: null,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: VisitorEventsPage(
          source: source,
          buildings: const [building, secondBuilding],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('2 sự kiện'), findsOneWidget);

    expect(find.byTooltip('Tòa nhà'), findsNothing);
    await tester.tap(find.text('Đang diễn ra').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Triển lãm'));
    await tester.pumpAndSettle();
    expect(find.text('1 sự kiện'), findsOneWidget);
    await tester.tap(find.text('Sắp diễn ra').first);
    await tester.pumpAndSettle();
    expect(find.text('0 sự kiện'), findsOneWidget);
    await tester.tap(find.text('Mọi loại'));
    await tester.pumpAndSettle();
    expect(find.text('Danh mục'), findsOneWidget);
    await tester.tap(find.text('Workshop'));
    await tester.pumpAndSettle();
    expect(find.text('1 sự kiện'), findsOneWidget);
    await tester.tap(find.text('Mọi loại'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bỏ lọc'));
    await tester.pumpAndSettle();
    expect(find.text('1 sự kiện'), findsOneWidget);
    await tester.tap(find.text('Tất cả').first);
    await tester.pumpAndSettle();
    expect(find.text('2 sự kiện'), findsOneWidget);
    expect(source.calls, ['b', 'second']);
  });

  testWidgets('Empty live buildings show empty state, not sample events', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: VisitorEventsPage(
          live: true,
          source: PerBuildingEvents(),
          buildingLoader: () async => [],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Chưa có sự kiện'), findsOneWidget);
    expect(find.text('Cuối tuần âm nhạc'), findsNothing);
    expect(find.textContaining('Dữ liệu sự kiện mẫu'), findsNothing);
  });
  test('event filtering ignores Vietnamese accents', () {
    expect(normalizeEventQuery('Âm nhạc ở Đồng Khởi'), 'am nhac o dong khoi');
  });
  test(
    'visitor event feed uses live endpoint and keeps published details',
    () async {
      final dio = Dio();
      RequestOptions? asked;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (o, h) {
            asked = o;
            h.resolve(
              Response(
                requestOptions: o,
                statusCode: 200,
                data: {
                  'success': true,
                  'data': [
                    {
                      'eventId': 'e',
                      'title': 'Workshop',
                      'description': 'Details',
                      'phase': 'UPCOMING',
                      'eventScope': 'POI',
                      'eventType': 'SALE',
                      'bannerUrl': 'https://example.com/event.jpg',
                      'startTime': '2026-10-15T12:00:00Z',
                      'endTime': '2026-10-15T14:00:00Z',
                      'poi': {
                        'poiId': 'p',
                        'poiName': 'Store',
                        'floorName': 'L2',
                      },
                    },
                    {'eventId': 'old', 'title': 'Ended', 'phase': 'ENDED'},
                  ],
                },
              ),
            );
          },
        ),
      );
      final events = await ApiVisitorEventSource(
        dio,
      ).live(building, scope: 'POI', poiId: 'p', type: 'SALE');
      expect(asked!.path, '/api/v1/buildings/b/events/live');
      expect(events, hasLength(1));
      expect(events.single.buildingId, 'b');
      expect(events.single.poiId, 'p');
      expect(asked!.queryParameters, {
        'scope': 'POI',
        'poiId': 'p',
        'type': 'SALE',
      });
      expect(events.single.scope, 'POI');
      expect(events.single.type, 'SALE');
      expect(events.single.bannerUrl, 'https://example.com/event.jpg');
      expect(events.single.startTime, isNotNull);
      expect(events.single.location, 'Store · L2');
      expect(events.single.schedule, contains('15/10/2026'));
    },
  );
  testWidgets(
    'event feed shows retry, never falls back to demo, then real detail',
    (tester) async {
      final source = FakeEvents();
      await tester.pumpWidget(
        MaterialApp(
          home: VisitorEventsPage(buildings: const [building], source: source),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Thử lại'), findsOneWidget);
      expect(find.text('Cuối tuần âm nhạc'), findsNothing);
      source.fail = false;
      await tester.tap(find.text('Thử lại'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Sự kiện từ BE'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Sự kiện từ BE'), findsOneWidget);
      expect(find.textContaining(building.name), findsWidgets);
      expect(find.textContaining('Dữ liệu sự kiện mẫu'), findsNothing);
      await tester.tap(find.text('Sự kiện từ BE'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Nội dung thật'),
        160,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Nội dung thật'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
