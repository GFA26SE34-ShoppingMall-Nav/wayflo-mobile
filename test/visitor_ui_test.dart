import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_remote_data_source.dart';
import 'package:wayflo_mobile/features/visitor/data/saved_places_store.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_offer.dart';
import 'package:wayflo_mobile/features/visitor/presentation/offer_detail_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/saved_places_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/poi_search_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_discovery_pages.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('offer selection shows supplied terms and merchant', (
    tester,
  ) async {
    const offer = VisitorOffer(
      id: 'offer-test',
      title: 'Chương trình kiểm thử',
      description: 'Nội dung từ nguồn dữ liệu.',
      merchantName: 'Cửa hàng kiểm thử',
      buildingName: 'Tòa nhà kiểm thử',
      terms: 'Điều kiện từ nguồn dữ liệu.',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VisitorOffersPage(onExplore: () {}, offers: const [offer]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(offer.title));
    await tester.tap(find.text(offer.title));
    await tester.pumpAndSettle();
    expect(find.byType(OfferDetailPage), findsOneWidget);
    await tester.scrollUntilVisible(find.text(offer.terms), 150);
    expect(find.text(offer.terms), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('saved POI can be reopened and removed from saved list', (
    tester,
  ) async {
    await SavedPlacesStore().setPoi(
      const VisitorPoi(id: 'p1', name: 'Địa điểm đã lưu'),
      true,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SavedPlacesPage(onBuilding: (_) {}, onExplore: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Địa điểm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Địa điểm đã lưu'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Bỏ lưu địa điểm'));
    await tester.tap(find.text('Bỏ lưu địa điểm'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Địa điểm đã lưu'), findsNothing);
    expect(find.text('Chưa lưu địa điểm nào'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('POI page follows BE DTO and does not expose IDs as location names', () {
    final page = VisitorPoiPage.decode({
      'success': true,
      'data': {
        'content': [
          {
            'poiId': 'p1',
            'poiName': 'Cà phê',
            'floorId': 'uuid-floor',
            'spaceId': 's1',
            'placed': true,
          },
        ],
        'last': false,
      },
    });
    expect(page.items.single.name, 'Cà phê');
    expect(page.items.single.buildingId, isNull);
    expect(page.items.single.locationLabel, isNot(contains('uuid')));
    expect(page.hasMore, isTrue);
  });

  test('building source uses search endpoint and reads all pages', () async {
    final dio = Dio();
    final pages = <int>[];
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          expect(options.path, '/api/v1/buildings/search');
          final page = options.queryParameters['page'] as int;
          pages.add(page);
          handler.resolve(
            Response(
              requestOptions: options,
              data: {
                'success': true,
                'data': {
                  'content': [
                    {
                      'buildingId': 'b$page',
                      'buildingName': 'Tòa nhà $page',
                      'latitude': 10.7,
                      'longitude': 106.7,
                    },
                  ],
                  'last': page == 1,
                },
              },
            ),
          );
        },
      ),
    );
    final result = await BuildingRemoteDataSource(dio).getBuildings();
    expect(pages, [0, 1]);
    expect(result.map((b) => b.id), ['b0', 'b1']);
    dio.close();
  });

  test(
    'POI bookmarks persist without duplicates and support removal',
    () async {
      final store = SavedPlacesStore();
      const poi = VisitorPoi(id: 'p1', name: 'Cà phê');
      await store.setPoi(poi, true);
      await store.setPoi(poi, true);
      expect((await store.readPois()).length, 1);
      await store.setPoi(poi, false);
      expect(await store.readPois(), isEmpty);
    },
  );

  testWidgets('search debounces and ignores a stale response', (tester) async {
    final pending = <String, Completer<VisitorPoiPage>>{};
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PoiSearchPage(
            loader: (query, page) =>
                (pending[query] = Completer<VisitorPoiPage>()).future,
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'ca');
    await tester.pump(const Duration(milliseconds: 200));
    expect(pending, isEmpty);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(find.byType(TextField), 'cafe');
    await tester.pump(const Duration(milliseconds: 400));
    pending['cafe']!.complete(
      const VisitorPoiPage([VisitorPoi(id: 'new', name: 'Kết quả mới')], false),
    );
    await tester.pump();
    pending['ca']!.complete(
      const VisitorPoiPage([VisitorPoi(id: 'old', name: 'Kết quả cũ')], false),
    );
    await tester.pumpAndSettle();
    expect(find.text('Kết quả mới'), findsOneWidget);
    expect(find.text('Kết quả cũ'), findsNothing);
    await tester.tap(find.byTooltip('Xóa tìm kiếm'));
    await tester.pumpAndSettle();
    expect(find.text('Bạn muốn tìm gì?'), findsOneWidget);
  });

  testWidgets('search retries failure, loads more, and opens POI details', (
    tester,
  ) async {
    var fail = true;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PoiSearchPage(
            loader: (query, page) async {
              if (fail) {
                fail = false;
                throw Exception('offline');
              }
              return VisitorPoiPage([
                VisitorPoi(id: 'p$page', name: 'Cửa hàng $page'),
              ], page == 0);
            },
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'cua');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Cửa hàng 0'), findsOneWidget);
    await tester.tap(find.text('Xem thêm địa điểm'));
    await tester.pumpAndSettle();
    expect(find.text('Cửa hàng 1'), findsOneWidget);
    await tester.tap(find.text('Cửa hàng 1'));
    await tester.pumpAndSettle();
    expect(find.byType(VisitorPoiDetailPage), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.byWidgetPredicate((widget) => widget is FilledButton),
    );
    expect(button.onPressed, isNull);
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(320, 640), const Size(740, 360)]) {
    testWidgets('new Visitor pages fit $size with large text', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final child in <Widget>[
        VisitorOffersPage(onExplore: () {}),
        const VisitorAssistantPage(),
        PoiSearchPage(loader: (_, _) async => const VisitorPoiPage([], false)),
        SavedPlacesPage(onBuilding: (_) {}, onExplore: () {}),
        const VisitorPoiDetailPage(
          poi: VisitorPoi(id: 'layout', name: 'Địa điểm'),
        ),
        const OfferDetailPage(
          offer: VisitorOffer(
            id: 'layout',
            title: 'Ưu đãi cửa hàng',
            description: 'Thông tin chương trình ưu đãi.',
            merchantName: 'Cửa hàng',
            buildingName: 'Tòa nhà',
            terms: 'Điều kiện áp dụng chương trình.',
          ),
        ),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: const TextScaler.linear(1.3),
              ),
              child: Scaffold(body: child),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '${child.runtimeType}');
      }
    });
  }
}
