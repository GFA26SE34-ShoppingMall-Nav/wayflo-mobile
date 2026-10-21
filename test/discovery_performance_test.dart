import 'dart:async';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/network/discovery_read_interceptor.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_remote_data_source.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_search_page.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_event_source.dart';
import 'support/fake_search_source.dart';
import 'support/fake_recommendation_source.dart';

class _Adapter implements HttpClientAdapter {
  int calls = 0;
  bool fail = false;
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? s,
    Future<void>? c,
  ) async {
    calls++;
    await Future<void>.delayed(const Duration(milliseconds: 10));
    return ResponseBody.fromString(
      '{"success":true,"data":{"content":[],"last":false}}',
      fail ? 500 : 200,
      headers: {
        'content-type': ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Events implements VisitorEventSource {
  final calls = <String>[];
  final gate = Completer<List<VisitorEvent>>();
  @override
  Future<List<VisitorEvent>> live(BuildingModel b) {
    calls.add(b.id);
    return gate.future;
  }
}

void main() {
  test(
    'coalesces duplicate reads, reuses cache, isolates accounts and refreshes',
    () async {
      final adapter = _Adapter();
      final cache = DiscoveryReadInterceptor();
      final dio = Dio()..httpClientAdapter = adapter;
      dio.interceptors.add(cache);
      await Future.wait([
        dio.get('/api/v1/buildings'),
        dio.get('/api/v1/buildings'),
      ]);
      expect(adapter.calls, 1);
      await dio.get('/api/v1/buildings');
      expect(adapter.calls, 1);
      await dio.get(
        '/api/v1/buildings',
        options: Options(headers: {'Authorization': 'account-2'}),
      );
      expect(adapter.calls, 2);
      cache.invalidate();
      await dio.get('/api/v1/buildings');
      expect(adapter.calls, 3);
      await dio.get('/api/v1/search');
      await dio.get('/api/v1/search');
      expect(adapter.calls, 5);
      dio.close();
    },
  );

  test('expired and failed reads are not reused', () async {
    final adapter = _Adapter();
    final dio = Dio()..httpClientAdapter = adapter;
    dio.interceptors.add(DiscoveryReadInterceptor(ttl: Duration.zero));
    await dio.get('/api/v1/buildings');
    await dio.get('/api/v1/buildings');
    expect(adapter.calls, 2);
    adapter.fail = true;
    await expectLater(
      dio.get('/api/v1/buildings'),
      throwsA(isA<DioException>()),
    );
    adapter.fail = false;
    await dio.get('/api/v1/buildings');
    expect(adapter.calls, 4);
    dio.close();
  });

  test('auth retry reusing RequestOptions cannot wait on itself', () async {
    final adapter = _Adapter()..fail = true;
    final dio = Dio()..httpClientAdapter = adapter;
    dio.interceptors.add(
      InterceptorsWrapper(
        onError: (error, handler) async {
          adapter.fail = false;
          handler.resolve(await dio.fetch(error.requestOptions));
        },
      ),
    );
    dio.interceptors.add(DiscoveryReadInterceptor());
    final response = await dio
        .get('/api/v1/buildings')
        .timeout(const Duration(seconds: 2));
    expect(response.statusCode, 200);
    expect(adapter.calls, 2);
    dio.close();
  });

  test(
    'one page retains continuation and uses explicit page and size',
    () async {
      final dio = Dio();
      final pages = <int>[];
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (o, h) {
            pages.add(o.queryParameters['page'] as int);
            expect(o.queryParameters['size'], 20);
            h.resolve(
              Response(
                requestOptions: o,
                data: {
                  'success': true,
                  'data': {
                    'content': [
                      {'buildingId': 'b${pages.last}', 'buildingName': 'Mall'},
                    ],
                    'last': pages.last == 1,
                  },
                },
              ),
            );
          },
        ),
      );
      final source = BuildingRemoteDataSource(dio);
      expect((await source.getBuildingsPage()).hasMore, true);
      expect(pages, [0]);
      expect((await source.getBuildingsPage(page: 1)).hasMore, false);
      expect(pages, [0, 1]);
      dio.close();
    },
  );

  testWidgets(
    'building search loads the next page without discarding prior items',
    (tester) async {
      final source = FakeSearchSource(
        respond: (c) async => SearchResult(
          searchId: 's',
          query: c.query,
          sections: [
            SearchSection(SearchResultType.building, 2, [
              buildingItem('${c.page}', 'Result ${c.page}'),
            ]),
          ],
        ),
      );
      final events = _Events()..gate.complete([]);
      await tester.pumpWidget(
        MaterialApp(
          home: BuildingSearchPage(
            initialBuildings: const [
              BuildingModel(
                id: 'context',
                name: 'Context',
                address: '',
                latitude: null,
                longitude: null,
              ),
            ],
            isLoading: false,
            hasLoadError: false,
            distanceForBuilding: (_) => null,
            categoryLoader: () async => [],
            searchSource: source,
            recommendationSource: FakeRecommendationSource(),
            eventSource: events,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Mall');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xem thêm tòa nhà'));
      await tester.pumpAndSettle();
      expect(source.calls.last.page, 1);
      expect(source.calls.last.types, [SearchResultType.building]);
      expect(find.text('Result 0'), findsOneWidget);
      expect(find.text('Result 1'), findsOneWidget);
      expect(find.text('Xem thêm tòa nhà'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );

  test('one building page does not drain subsequent pages', () async {
    final adapter = _Adapter();
    final dio = Dio()..httpClientAdapter = adapter;
    final result = await BuildingRemoteDataSource(dio).getBuildingsPage();
    expect(adapter.calls, 1);
    expect(result.items, isEmpty);
    dio.close();
  });

  testWidgets(
    'search does not eagerly load events; slow events do not block results',
    (tester) async {
      final events = _Events();
      final source = FakeSearchSource(
        respond: (c) async => searchResult(
          c.query,
          buildings: [buildingItem('0', 'Mall result')],
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: BuildingSearchPage(
            initialBuildings: List.generate(
              10,
              (i) => BuildingModel(
                id: '$i',
                name: 'Mall $i',
                address: '',
                latitude: null,
                longitude: null,
              ),
            ),
            isLoading: false,
            hasLoadError: false,
            distanceForBuilding: (_) => null,
            categoryLoader: () async => [],
            searchSource: source,
            recommendationSource: FakeRecommendationSource(),
            eventSource: events,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(events.calls, isEmpty);
      await tester.enterText(find.byType(TextField), 'Mall');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 50));
      expect(source.calls, hasLength(1));
      expect(events.calls, hasLength(3));
      expect(find.text('Mall 0'), findsOneWidget);
      events.gate.complete([]);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tải thêm sự kiện theo tòa nhà'));
      await tester.pumpAndSettle();
      expect(events.calls, hasLength(6));
      await tester.pumpWidget(const SizedBox());
    },
  );
}
