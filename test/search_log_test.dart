import 'package:dio/dio.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_search_page.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';
import 'package:wayflo_mobile/features/search/data/search_source.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'support/fake_search_source.dart';

const _mall = BuildingModel(
  id: 'mall',
  name: 'Vincom Bà Triệu',
  address: '191 Bà Triệu',
  latitude: 21.01,
  longitude: 105.85,
);

Widget _page(FakeSearchSource source, {List<VisitorPoi>? categoryPois}) =>
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async {
                final picked = await Navigator.of(context).push<BuildingModel>(
                  MaterialPageRoute(
                    builder: (_) => BuildingSearchPage(
                      initialBuildings: const [_mall],
                      isLoading: false,
                      hasLoadError: false,
                      distanceForBuilding: (_) => null,
                      categoryLoader: () async => [],
                      poiLoader: (query, page) async =>
                          VisitorPoiPage(categoryPois ?? const [], false),
                      searchSource: source,
                    ),
                  ),
                );
                if (picked != null && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'picked ${picked.name} at ${picked.latitude}',
                      ),
                    ),
                  );
                }
              },
              child: const Text('open search'),
            ),
          ),
        ),
      ),
    );

Future<void> _open(WidgetTester tester, FakeSearchSource source) async {
  await tester.pumpWidget(_page(source));
  await tester.tap(find.text('open search'));
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

void main() {
  late Interceptor detailApi;
  setUp(() {
    detailApi = InterceptorsWrapper(
      onRequest: (r, h) {
        if (r.path.contains('/pois/')) {
          h.resolve(
            Response(
              requestOptions: r,
              data: {
                'success': true,
                'data': {
                  'poiId': r.path.split('/').last,
                  'poiName': 'Highlands Coffee',
                  'buildingId': 'mall',
                },
              },
            ),
          );
        } else if (r.path == '/api/v1/poi-categories') {
          h.resolve(
            Response(requestOptions: r, data: {'success': true, 'data': []}),
          );
        } else {
          // Keep child-page supplementary reads isolated from the real server.
          h.resolve(
            Response(requestOptions: r, data: {'success': true, 'data': []}),
          );
        }
      },
    );
    AppDependencies.dioClient.dio.interceptors.insert(0, detailApi);
  });
  tearDown(() => AppDependencies.dioClient.dio.interceptors.remove(detailApi));
  testWidgets(
    'cancelling clear history preserves entries and sends no deletion',
    (tester) async {
      final source = FakeSearchSource(
        recent: [const RecentSearch('Starbucks', 'starbucks')],
      );
      await _open(tester, source);
      await tester.tap(find.text('Xóa tất cả'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hủy'));
      await tester.pumpAndSettle();
      expect(source.cleared, false);
      expect(find.text('Starbucks'), findsOneWidget);
    },
  );

  group('the home search calls GET /api/v1/search', () {
    testWidgets('keystrokes send one TYPING call after the pause', (
      tester,
    ) async {
      final source = FakeSearchSource();
      await _open(tester, source);

      await tester.enterText(find.byType(TextField), 'c');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(find.byType(TextField), 'ca');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(find.byType(TextField), 'cafe');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(source.calls, hasLength(1));
      expect(source.calls.single.query, 'cafe');
      expect(source.calls.single.trigger, SearchTrigger.typing);
      expect(source.calls.single.buildingId, isNull);
    });

    testWidgets('Enter sends SUBMIT', (tester) async {
      final source = FakeSearchSource();
      await _open(tester, source);
      await _type(tester, 'cafe');

      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      expect(source.calls.last.trigger, SearchTrigger.submit);
      expect(source.calls.last.query, 'cafe');
    });

    testWidgets('a POI picked is reported with the search shown', (
      tester,
    ) async {
      final source = FakeSearchSource(
        respond: (call) async => searchResult(
          call.query,
          searchId: 'L1',
          pois: [poiItem('hl', 'Highlands Coffee', buildingId: 'mall')],
        ),
      );
      await _open(tester, source);
      await _type(tester, 'highlands');

      await tester.tap(find.text('Highlands Coffee'));
      await tester.pumpAndSettle();

      expect(source.picks, [('L1', SearchResultType.poi, 'hl')]);
    });

    testWidgets('a building picked is reported and opened with its position', (
      tester,
    ) async {
      final source = FakeSearchSource(
        respond: (call) async => searchResult(
          call.query,
          searchId: 'L9',
          buildings: [buildingItem('mall', 'Vincom Bà Triệu')],
        ),
      );
      await _open(tester, source);
      await _type(tester, 'vincom');

      await tester.tap(find.text('Vincom Bà Triệu'));
      await tester.pumpAndSettle();

      expect(source.picks, [('L9', SearchResultType.building, 'mall')]);
      expect(find.text('picked Vincom Bà Triệu at 21.01'), findsOneWidget);
    });

    testWidgets('nothing is reported when the search was not logged', (
      tester,
    ) async {
      final source = FakeSearchSource(
        respond: (call) async => searchResult(
          call.query,
          searchId: null,
          pois: [poiItem('hl', 'Highlands Coffee')],
        ),
      );
      await _open(tester, source);
      await _type(tester, 'highlands');

      await tester.tap(find.text('Highlands Coffee'));
      await tester.pumpAndSettle();

      expect(source.picks, isEmpty);
    });

    testWidgets('see more asks for the next page of POIs only', (tester) async {
      final source = FakeSearchSource(
        respond: (call) async => searchResult(
          call.query,
          pois: [poiItem('p${call.page}', 'Place ${call.page}')],
          poiTotal: 2,
        ),
      );
      await _open(tester, source);
      await _type(tester, 'place');

      await tester.tap(find.widgetWithText(ChoiceChip, 'Cửa hàng'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Xem thêm địa điểm'));
      await tester.tap(find.text('Xem thêm địa điểm'));
      await tester.pumpAndSettle();

      expect(source.calls.last.page, 1);
      expect(source.calls.last.types, [SearchResultType.poi]);
      expect(find.text('Place 0'), findsOneWidget);
      expect(find.text('Place 1'), findsOneWidget);
      expect(find.text('Xem thêm địa điểm'), findsNothing);
    });

    testWidgets('a category result opens that category', (tester) async {
      final source = FakeSearchSource(
        respond: (call) async => searchResult(
          call.query,
          categories: [categoryItem('wc', 'Nhà vệ sinh')],
        ),
      );
      await tester.pumpWidget(
        _page(
          source,
          categoryPois: const [VisitorPoi(id: 'wc-1', name: 'WC tầng 1')],
        ),
      );
      await tester.tap(find.text('open search'));
      await tester.pumpAndSettle();
      await _type(tester, 'toilet');

      await tester.tap(find.text('Nhà vệ sinh'));
      await tester.pumpAndSettle();

      expect(find.text('WC tầng 1'), findsOneWidget);
      expect(source.picks, isEmpty);
    });
  });

  group('recent searches', () {
    testWidgets('show under the empty box and search again as a suggestion', (
      tester,
    ) async {
      final source = FakeSearchSource(
        recent: [const RecentSearch('Cà phê', 'ca phe')],
      );
      await _open(tester, source);
      expect(find.text('Gần đây'), findsOneWidget);

      await tester.tap(find.text('Cà phê'));
      await tester.pumpAndSettle();

      expect(source.calls.last.query, 'Cà phê');
      expect(source.calls.last.trigger, SearchTrigger.suggestion);
    });

    testWidgets('× hides one', (tester) async {
      final source = FakeSearchSource(
        recent: [
          const RecentSearch('Cà phê', 'ca phe'),
          const RecentSearch('toilet', 'toilet'),
        ],
      );
      await _open(tester, source);

      await tester.tap(find.byTooltip('Xóa "Cà phê"'));
      await tester.pumpAndSettle();

      expect(source.hidden, ['ca phe']);
      expect(find.text('Cà phê'), findsNothing);
      expect(find.text('toilet'), findsOneWidget);
    });

    testWidgets('a failed × puts the search back', (tester) async {
      final source = FakeSearchSource(
        recent: [const RecentSearch('toilet', 'toilet')],
        failHide: true,
      );
      await _open(tester, source);

      await tester.tap(find.byTooltip('Xóa "toilet"'));
      await tester.pumpAndSettle();

      expect(find.text('toilet'), findsOneWidget);
      expect(find.text('Không xóa được, thử lại.'), findsOneWidget);
    });

    testWidgets('clear all empties the list', (tester) async {
      final source = FakeSearchSource(
        recent: [const RecentSearch('Cà phê', 'ca phe')],
      );
      await _open(tester, source);

      await tester.tap(find.text('Xóa tất cả'));
      await tester.pumpAndSettle();
      expect(source.cleared, isFalse);
      await tester.tap(find.widgetWithText(TextButton, 'Xóa tất cả').last);
      await tester.pumpAndSettle();

      expect(source.cleared, isTrue);
      expect(find.text('Gần đây'), findsNothing);
      expect(
        find.text('Tìm tên địa điểm hoặc chọn danh mục để bắt đầu.'),
        findsOneWidget,
      );
    });
  });

  group('ApiSearchSource', () {
    late Dio dio;
    late List<RequestOptions> requests;

    setUp(() {
      dio = Dio();
      requests = [];
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests.add(options);
            handler.resolve(
              Response(
                requestOptions: options,
                data: {
                  'success': true,
                  'data': {
                    'searchId': 'L1',
                    'query': 'Cà phê',
                    'sections': [
                      {
                        'type': 'POI',
                        'total': 1,
                        'items': [
                          {
                            'type': 'POI',
                            'id': 'hl',
                            'name': 'Highlands Coffee',
                            'subtitle': 'Vincom · Tầng 2',
                            'buildingId': 'mall',
                            'floorId': 'f2',
                            'spaceId': 's1',
                            'buildingName': 'Vincom',
                            'floorName': 'Tầng 2',
                          },
                        ],
                      },
                      {'type': 'EVENT', 'total': 3, 'items': []},
                    ],
                  },
                },
              ),
            );
          },
        ),
      );
    });

    tearDown(() => dio.close());

    test('sends the query, why it was sent and where', () async {
      final result = await ApiSearchSource(dio).search(
        'Cà phê',
        trigger: SearchTrigger.submit,
        buildingId: 'mall',
        types: const [SearchResultType.poi],
      );

      final request = requests.single;
      expect(request.path, '/api/v1/search');
      expect(request.queryParameters['q'], 'Cà phê');
      expect(request.queryParameters['trigger'], 'SUBMIT');
      expect(request.queryParameters['buildingId'], 'mall');
      expect(request.queryParameters['types'], 'POI');
      expect(request.queryParameters.containsKey('page'), isFalse);

      expect(result.searchId, 'L1');
      // a kind this app does not know (EVENT) is skipped
      expect(result.sections.map((s) => s.type), [SearchResultType.poi]);
      final poi = result.items(SearchResultType.poi).single.toVisitorPoi();
      expect(poi.locationLabel, 'Vincom · Tầng 2');
      expect(poi.spaceId, 's1');
      expect(poi.placed, isTrue);
    });

    test('reports the pick', () async {
      await ApiSearchSource(dio).select('L1', SearchResultType.poi, 'hl');

      final request = requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/api/v1/search/L1/selection');
      expect(request.data, {'type': 'POI', 'id': 'hl'});
    });
  });
}
