import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_search_page.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/personalization/data/models/poi_category_model.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';

void main() {
  testWidgets(
    'Unified search finds demo events without accents and opens details',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: BuildingSearchPage(
            initialBuildings: const [],
            isLoading: false,
            hasLoadError: false,
            distanceForBuilding: (_) => null,
            categoryLoader: () async => [],
            poiLoader: (_, _) async => const VisitorPoiPage([], false),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'am nhac');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Sự kiện'), findsOneWidget);
      expect(find.text('Cuối tuần âm nhạc'), findsOneWidget);
      expect(find.text('Chưa tìm thấy địa điểm'), findsNothing);
      await tester.tap(find.text('Cuối tuần âm nhạc'));
      await tester.pumpAndSettle();
      expect(find.text('Sân khấu tại sảnh trung tâm'), findsOneWidget);
      await tester.tap(find.text('Đóng'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Xóa tìm kiếm'));
      await tester.pumpAndSettle();
      expect(find.text('Cuối tuần âm nhạc'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Unified search ignores stale responses and clears both groups', (
    tester,
  ) async {
    final first = Completer<VisitorPoiPage>();
    await tester.pumpWidget(
      MaterialApp(
        home: BuildingSearchPage(
          initialBuildings: const [],
          isLoading: false,
          hasLoadError: false,
          distanceForBuilding: (_) => null,
          categoryLoader: () async => [],
          poiLoader: (query, page) => query == 'Old'
              ? first.future
              : Future.value(
                  const VisitorPoiPage([
                    VisitorPoi(id: 'new', name: 'New place'),
                  ], false),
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
    first.complete(
      const VisitorPoiPage([VisitorPoi(id: 'old', name: 'Old place')], false),
    );
    await tester.pumpAndSettle();
    expect(find.text('New place'), findsOneWidget);
    expect(find.text('Old place'), findsNothing);
    await tester.tap(find.byTooltip('Xóa tìm kiếm'));
    await tester.pumpAndSettle();
    expect(find.text('New place'), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('POI failure does not hide matching buildings and retry works', (
    tester,
  ) async {
    var attempts = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: BuildingSearchPage(
          initialBuildings: const [
            BuildingModel(
              id: 'b',
              name: 'Mall One',
              address: 'Quận 1',
              latitude: null,
              longitude: null,
            ),
          ],
          isLoading: false,
          hasLoadError: false,
          distanceForBuilding: (_) => null,
          categoryLoader: () async => [],
          poiLoader: (_, _) async {
            if (++attempts == 1) throw StateError('network');
            return const VisitorPoiPage([
              VisitorPoi(id: 'p', name: 'Mall shop'),
            ], false);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Mall');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Mall One'), findsOneWidget);
    expect(find.text('Chưa tải được cửa hàng, tiện ích'), findsOneWidget);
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
      expect(request!.path, '/api/v1/pois/search');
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
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ẩm thực'), findsOneWidget);
      expect(find.text('Mua sắm'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Tòa nhà, POI, sự kiện…'), findsOneWidget);
      await tester.tap(find.text('Ẩm thực'));
      await tester.pumpAndSettle();
      expect(find.text('Quán ngon'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Phở');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Tất cả'));
      await tester.pumpAndSettle();
      expect(find.text('Phở Mall'), findsOneWidget);
      expect(find.text('Quán ngon'), findsOneWidget);
      expect(find.text('Tòa nhà'), findsOneWidget);
      expect(find.text('Cửa hàng & tiện ích'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      await tester.tap(find.byTooltip('Xóa tìm kiếm'));
      await tester.pumpAndSettle();
      expect(find.text('Quán ngon'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
