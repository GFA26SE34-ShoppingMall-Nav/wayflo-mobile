import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_search_page.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/personalization/data/models/poi_category_model.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';
import 'package:wayflo_mobile/features/search/presentation/search_discovery_ui.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_event_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_widgets.dart';
import 'support/fake_search_source.dart';

class SearchEvents implements VisitorEventSource {
  @override
  Future<List<VisitorEvent>> live(BuildingModel building) async => [
    VisitorEvent(
      id: 'real-event',
      buildingId: building.id,
      title: 'Âm nhạc từ BE',
      building: building.name,
      location: 'Sân khấu tại sảnh trung tâm',
      schedule: 'Lịch từ BE',
      description: 'Chi tiết từ API',
      isOngoing: true,
      icon: Icons.event_outlined,
    ),
  ];
}

void main() {
  testWidgets(
    'Unified search finds live events without accents and opens feed details',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: BuildingSearchPage(
            initialBuildings: const [
              BuildingModel(
                id: 'b',
                name: 'Tòa nhà',
                address: '',
                latitude: null,
                longitude: null,
              ),
            ],
            eventSource: SearchEvents(),
            isLoading: false,
            hasLoadError: false,
            distanceForBuilding: (_) => null,
            categoryLoader: () async => [],
            searchSource: FakeSearchSource(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'am nhac');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Sự kiện'), findsWidgets);
      expect(find.text('Âm nhạc từ BE'), findsOneWidget);
      expect(find.text('Cuối tuần âm nhạc'), findsNothing);
      expect(find.text('Chưa tìm thấy địa điểm'), findsNothing);
      await tester.ensureVisible(find.text('Âm nhạc từ BE'));
      await tester.pumpAndSettle();
      final eventTile = find.ancestor(
        of: find.text('Âm nhạc từ BE'),
        matching: find.byType(VisitorPlaceTile),
      );
      tester.widget<VisitorPlaceTile>(eventTile).onTap();
      await tester.pumpAndSettle();
      expect(find.text('Khu vực chung của tòa nhà'), findsOneWidget);
      await tester.tap(find.byTooltip('Quay lại'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Xóa tìm kiếm'));
      await tester.pumpAndSettle();
      expect(find.text('Âm nhạc từ BE'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Unified search ignores stale responses and clears both groups', (
    tester,
  ) async {
    final first = Completer<SearchResult>();
    await tester.pumpWidget(
      MaterialApp(
        home: BuildingSearchPage(
          initialBuildings: const [],
          isLoading: false,
          hasLoadError: false,
          distanceForBuilding: (_) => null,
          categoryLoader: () async => [],
          searchSource: FakeSearchSource(
            respond: (call) => call.query == 'Old'
                ? first.future
                : Future.value(
                    searchResult('New', pois: [poiItem('new', 'New place')]),
                  ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Old');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(find.byType(TextField), 'New');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    first.complete(searchResult('Old', pois: [poiItem('old', 'Old place')]));
    await tester.pumpAndSettle();
    expect(find.text('New place'), findsOneWidget);
    expect(find.text('Old place'), findsNothing);
    await tester.tap(find.byTooltip('Xóa tìm kiếm'));
    await tester.pumpAndSettle();
    expect(find.text('New place'), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('A failed search shows the reason and retry works', (
    tester,
  ) async {
    var attempts = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: BuildingSearchPage(
          initialBuildings: const [],
          isLoading: false,
          hasLoadError: false,
          distanceForBuilding: (_) => null,
          categoryLoader: () async => [],
          searchSource: FakeSearchSource(
            respond: (call) async {
              if (++attempts == 1) throw StateError('network');
              return searchResult(
                'Mall',
                buildings: [buildingItem('b', 'Mall One', address: 'Quận 1')],
                pois: [poiItem('p', 'Mall shop')],
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Mall');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Chưa tải được kết quả tìm kiếm'), findsOneWidget);
    await tester.ensureVisible(find.text('Thử lại'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Mall One'), findsOneWidget);
    expect(find.text('Mall shop'), findsOneWidget);
  });

  test(
    'Category search uses categoryId without needing a name keyword',
    () async {
      final dio = Dio();
      RequestOptions? request;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            request = options;
            handler.resolve(
              Response(
                requestOptions: options,
                data: {
                  'success': true,
                  'data': {'content': [], 'last': true},
                },
              ),
            );
          },
        ),
      );
      await VisitorPoiSource(dio).search('', 0, categoryId: 'food-id');
      expect(request!.path, '/api/v1/pois');
      expect(request!.queryParameters['categoryId'], 'food-id');
      expect(request!.queryParameters.containsKey('keyword'), isFalse);
      await VisitorPoiSource(dio).search('Phở', 1, categoryId: 'food-id');
      expect(request!.queryParameters['keyword'], 'Phở');
      expect(request!.queryParameters['categoryId'], 'food-id');
      expect(request!.queryParameters['page'], 1);
      dio.close();
    },
  );

  for (final size in [const Size(320, 640), const Size(740, 360)]) {
    testWidgets('One search field combines building and POI results at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: BuildingSearchPage(
            initialBuildings: const [
              BuildingModel(
                id: 'building-1',
                name: 'Phở Mall',
                address: 'Quận 1',
                latitude: 10.8,
                longitude: 106.7,
              ),
            ],
            isLoading: false,
            hasLoadError: false,
            distanceForBuilding: (_) => null,
            categoryLoader: () async => const [
              PoiCategoryModel(categoryId: 'food-id', name: 'Ẩm thực'),
              PoiCategoryModel(categoryId: 'shop-id', name: 'Mua sắm'),
            ],
            poiLoader: (query, page) async => const VisitorPoiPage([
              VisitorPoi(id: 'poi-1', name: 'Quán ngon'),
            ], false),
            searchSource: FakeSearchSource(
              respond: (call) async => searchResult(
                call.query,
                buildings: [buildingItem('building-1', 'Phở Mall')],
                pois: [poiItem('poi-1', 'Quán ngon')],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ẩm thực'), findsOneWidget);
      expect(find.text('Mua sắm'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Bạn muốn đi đâu?'), findsOneWidget);
      final openCategories = find.byTooltip('Mở danh mục');
      await tester.scrollUntilVisible(
        openCategories.hitTestable(),
        100,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('place-search-scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(openCategories);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(SearchCategorySheet),
          matching: find.text('Ẩm thực'),
        ),
      );
      await tester.pumpAndSettle();
      if (find.text('Quán ngon').evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          find.text('Quán ngon'),
          80,
          scrollable: find
              .descendant(
                of: find.byKey(const ValueKey('place-search-scroll')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
      }
      expect(find.text('Quán ngon'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Phở');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Mở danh mục'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bỏ lọc'));
      await tester.pumpAndSettle();
      expect(find.text('Phở Mall'), findsOneWidget);
      expect(find.text('Tòa nhà'), findsWidgets);
      // Result cards now include a thumbnail. A short landscape viewport can
      // scroll to the POI section instead of requiring both groups onscreen.
      if (find.text('Quán ngon').evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          find.text('Quán ngon'),
          80,
          scrollable: find
              .descendant(
                of: find.byKey(const ValueKey('place-search-scroll')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
      }
      expect(find.text('Quán ngon'), findsOneWidget);
      expect(find.text('Cửa hàng & tiện ích'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      await tester.tap(find.byTooltip('Xóa tìm kiếm'));
      await tester.pumpAndSettle();
      expect(find.text('Quán ngon'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
