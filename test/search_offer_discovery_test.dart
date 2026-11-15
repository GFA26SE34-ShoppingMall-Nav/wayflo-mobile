import 'package:wayflo_mobile/features/visitor/presentation/visitor_discovery_pages.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_search_page.dart';
import 'package:wayflo_mobile/features/promotions/data/promotion_source.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';
import 'package:wayflo_mobile/features/search/presentation/search_promotion_results.dart';
import 'support/fake_search_source.dart';

StorePromotion offer(String id, {String building = 'b'}) => StorePromotion(
  id: id,
  title: 'Mua 1 tặng 1 $id',
  description: '',
  poiId: 'p$id',
  buildingId: building,
  poiName: 'Store $id',
  buildingName: 'Mall $building',
  phase: 'ONGOING',
);

void main() {
  test('global feed respects page/building and excludes upcoming', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (o, h) {
          expect(o.path, '/api/v1/promotions/live');
          expect(o.queryParameters['page'], 2);
          expect(o.queryParameters['buildingId'], 'b');
          h.resolve(
            Response(
              requestOptions: o,
              data: {
                'success': true,
                'data': {
                  'last': false,
                  'content': [
                    for (final phase in ['ONGOING', 'UPCOMING'])
                      {
                        'promotionId': phase,
                        'title': phase,
                        'phase': phase,
                        'pois': [
                          {
                            'poiId': 'p',
                            'poiName': 'Store',
                            'buildingId': 'b',
                            'buildingName': 'Mall',
                          },
                        ],
                      },
                  ],
                },
              },
            ),
          );
        },
      ),
    );
    final result = await ApiPromotionSource(
      dio,
    ).discover(page: 2, buildingId: 'b');
    expect(result.items.single.buildingName, 'Mall');
    expect(result.hasMore, true);
  });
  for (final scale in [1.0, 1.6]) {
    testWidgets(
      'compact preview delegates all offers without expanding inline $scale',
      (t) async {
        t.view.physicalSize = const Size(320, 800);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final pages = <int>[];
        var openedAll = 0;
        await t.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: Scaffold(
                body: SingleChildScrollView(
                  child: SearchPromotionResults(
                    onViewAll: () => openedAll++,
                    loader: (p) async {
                      pages.add(p);
                      return PromotionFeedPage([offer('$p')], p == 0);
                    },
                  ),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(find.text('Ưu đãi nổi bật'), findsOneWidget);
        expect(find.text('Mall b'), findsOneWidget);
        await t.tap(find.text('Xem tất cả'));
        await t.pumpAndSettle();
        expect(openedAll, 1);
        expect(pages, [0]);
        expect(find.text('Xem thêm ưu đãi'), findsNothing);
        expect(find.text('Store 1'), findsNothing);
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets('offer keyword does not issue unrelated POI search', (t) async {
    final source = FakeSearchSource();
    await t.pumpWidget(
      MaterialApp(
        home: BuildingSearchPage(
          initialBuildings: const [],
          isLoading: false,
          hasLoadError: false,
          distanceForBuilding: (_) => null,
          categoryLoader: () async => [],
          searchSource: source,
          promotionSearchLoader: (_) async =>
              PromotionFeedPage([offer('1')], false),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'ưu đãi');
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle();
    expect(source.calls, isEmpty);
    expect(find.text('Ưu đãi nổi bật'), findsOneWidget);
    expect(find.text('Store 1'), findsOneWidget);
    await t.tap(find.text('Xem tất cả'));
    // Verify navigation independently of the destination's live API loading.
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(VisitorOffersPage), findsOneWidget);
    expect(find.text('Đang diễn ra'), findsOneWidget);
    expect(find.text('Sắp diễn ra'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('Store 1'), findsOneWidget);
    expect(source.calls, isEmpty);
    expect(t.takeException(), isNull);
  });
  testWidgets('offers stable-prioritized within loaded POI search results', (
    t,
  ) async {
    var calls = 0;
    final source = FakeSearchSource(
      respond: (call) async => searchResult(
        call.query,
        pois: [
          for (final id in ['0', '1', '2'])
            SearchItem(
              type: SearchResultType.poi,
              id: 'p$id',
              name: 'Store $id',
              buildingId: 'b',
              buildingName: 'Mall',
            ),
        ],
      ),
    );
    await t.pumpWidget(
      MaterialApp(
        home: BuildingSearchPage(
          initialBuildings: const [],
          isLoading: false,
          hasLoadError: false,
          distanceForBuilding: (_) => null,
          categoryLoader: () async => [],
          searchSource: source,
          promotionLoader: (_) async {
            calls++;
            return [offer('2')];
          },
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'store');
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle();
    expect(calls, 1);
    expect(find.text('Store 2'), findsOneWidget);
    expect(find.text('Store 1'), findsNothing);
    expect(
      t.getTopLeft(find.text('Store 2')).dy,
      lessThan(t.getTopLeft(find.text('Store 0')).dy),
    );
  });
}
