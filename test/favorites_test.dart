import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/favorites/data/favorites_models.dart';
import 'package:wayflo_mobile/features/favorites/data/favorites_source.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/saved_places_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';

import 'support/fake_favorites_source.dart';

const _pho = SearchItem(
  type: SearchResultType.poi,
  id: 'pho',
  name: 'Phở 24',
  subtitle: 'Wayflo Demo Mall · Tầng 2',
  buildingId: 'mall',
  buildingName: 'Wayflo Demo Mall',
  floorId: 'f2',
  floorName: 'Tầng 2',
  spaceId: 'room-7',
);

void main() {
  group('FavoriteList and FavoriteIds', () {
    test('read the buildings and POIs as a search result carries them', () {
      final list = FavoriteList.fromJson({
        'buildings': [
          {'type': 'BUILDING', 'id': 'mall', 'name': 'Mall', 'subtitle': 'Q1'},
        ],
        'pois': [
          {
            'type': 'POI',
            'id': 'pho',
            'name': 'Phở 24',
            'buildingId': 'mall',
            'floorName': 'Tầng 2',
            'spaceId': 'room-7',
          },
          {'id': '', 'name': 'no id'},
        ],
        'unavailable': 2,
      });

      expect(list.buildings.single.name, 'Mall');
      expect(list.pois.single.toVisitorPoi().placed, isTrue);
      expect(list.pois.single.toVisitorPoi().spaceId, 'room-7');
      expect(list.unavailable, 2);
    });

    test('an empty answer is an empty list', () {
      final list = FavoriteList.fromJson(const {});
      expect(list.buildings, isEmpty);
      expect(list.pois, isEmpty);
      expect(list.unavailable, 0);
      expect(FavoriteIds.fromJson(const {}).poiIds, isEmpty);
    });

    test('ids are a set of strings', () {
      final ids = FavoriteIds.fromJson({
        'buildingIds': ['b1'],
        'poiIds': ['p1', 'p1', 'p2'],
      });
      expect(ids.buildingIds, {'b1'});
      expect(ids.poiIds, {'p1', 'p2'});
    });
  });

  group('ApiFavoritesSource', () {
    late Dio dio;
    late List<RequestOptions> requests;
    late (int, Object?) Function(RequestOptions) reply;

    setUp(() {
      dio = Dio();
      requests = [];
      reply = (_) => (204, null);
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests.add(options);
            final (status, body) = reply(options);
            final response = Response<Object?>(
              requestOptions: options,
              statusCode: status,
              data: body,
            );
            if (status >= 400) {
              handler.reject(
                DioException(
                  requestOptions: options,
                  type: DioExceptionType.badResponse,
                  response: response,
                ),
              );
            } else {
              handler.resolve(response);
            }
          },
        ),
      );
    });

    tearDown(() => dio.close());

    test('saves a POI with PUT and removes it with DELETE', () async {
      final source = ApiFavoritesSource(dio);
      await source.setPoi('p 1', true);
      await source.setPoi('p 1', false);

      expect(requests.map((r) => r.method), ['PUT', 'DELETE']);
      expect(requests.map((r) => r.path).toSet(), {
        '/api/v1/accounts/me/favorites/pois/p%201',
      });
    });

    test('saves and removes a building on its own path', () async {
      final source = ApiFavoritesSource(dio);
      await source.setBuilding('b1', true);
      await source.setBuilding('b1', false);

      expect(requests.map((r) => '${r.method} ${r.path}'), [
        'PUT /api/v1/accounts/me/favorites/buildings/b1',
        'DELETE /api/v1/accounts/me/favorites/buildings/b1',
      ]);
    });

    test('reads the list', () async {
      reply = (_) => (
        200,
        {
          'success': true,
          'data': {
            'buildings': <Object>[],
            'pois': [
              {'type': 'POI', 'id': 'pho', 'name': 'Phở 24'},
            ],
            'unavailable': 1,
          },
        },
      );

      final list = await ApiFavoritesSource(dio).list();

      expect(requests.single.path, '/api/v1/accounts/me/favorites');
      expect(list.pois.single.id, 'pho');
      expect(list.unavailable, 1);
    });

    test('reads the ids', () async {
      reply = (_) => (
        200,
        {
          'success': true,
          'data': {
            'buildingIds': ['b1'],
            'poiIds': ['p1'],
          },
        },
      );

      final ids = await ApiFavoritesSource(dio).ids();

      expect(requests.single.path, '/api/v1/accounts/me/favorites/ids');
      expect(ids.buildingIds, {'b1'});
      expect(ids.poiIds, {'p1'});
    });

    test(
      'a failure is an AppException the visitor can be told about',
      () async {
        reply = (_) => (
          404,
          {
            'success': false,
            'error': {'code': 'RESOURCE_NOT_FOUND', 'message': 'POI not found'},
          },
        );

        await expectLater(
          ApiFavoritesSource(dio).setPoi('gone', true),
          throwsA(isA<AppException>()),
        );
      },
    );
  });

  group('SavedPlacesPage', () {
    Future<void> open(
      WidgetTester tester,
      FavoritesSource favorites, {
      List<BuildingModel> opened = const [],
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SavedPlacesPage(
              onBuilding: opened.add,
              onExplore: () {},
              favorites: favorites,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('lists the POIs saved on the account, latest first', (
      tester,
    ) async {
      final favorites = FakeFavoritesSource(
        pois: [
          _pho,
          const SearchItem(
            type: SearchResultType.poi,
            id: 'zara',
            name: 'Zara',
            buildingName: 'Wayflo Demo Mall',
            floorName: 'Tầng 1',
          ),
        ],
      );

      await open(tester, favorites);
      await tester.tap(find.text('Địa điểm'));
      await tester.pumpAndSettle();

      final zara = tester.getTopLeft(find.text('Zara')).dy;
      final pho = tester.getTopLeft(find.text('Phở 24')).dy;
      expect(zara, lessThan(pho));
      expect(find.text('Wayflo Demo Mall · Tầng 1'), findsOneWidget);
    });

    testWidgets('filters cached places immediately and bookmark removes them', (
      tester,
    ) async {
      final favorites = FakeFavoritesSource(pois: [_pho]);
      await open(tester, favorites);
      favorites.failure = StateError('offline after initial load');
      await tester.tap(find.text('Tòa nhà'));
      await tester.pump();
      expect(find.text('Phở 24'), findsNothing);
      await tester.tap(find.text('Địa điểm'));
      await tester.pump();
      expect(find.text('Phở 24'), findsOneWidget);
      expect(find.text('Chưa tải được danh sách'), findsNothing);
      await tester.tap(find.text('Tất cả'));
      await tester.pump();
      expect(find.text('Phở 24'), findsOneWidget);
      favorites.failure = null;
      await tester.tap(find.byTooltip('Bỏ lưu Phở 24'));
      await tester.pumpAndSettle();
      expect(find.text('Phở 24'), findsNothing);
      expect(favorites.pois, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('saved rows and tabs fit narrow screens with large text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(
            body: SavedPlacesPage(
              onBuilding: (_) {},
              onExplore: () {},
              favorites: FakeFavoritesSource(pois: [_pho]),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Địa điểm'));
      await tester.pumpAndSettle();
      expect(find.text('Phở 24'), findsOneWidget);
      expect(find.byTooltip('Bỏ lưu Phở 24').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('says how many saved places cannot be shown now', (
      tester,
    ) async {
      await open(tester, FakeFavoritesSource(pois: [_pho], unavailable: 2));

      expect(
        find.text('Một số nơi đã lưu hiện không còn khả dụng.'),
        findsOneWidget,
      );
    });

    testWidgets('tells the visitor when the list cannot be loaded', (
      tester,
    ) async {
      await open(
        tester,
        FakeFavoritesSource()..failure = StateError('offline'),
      );

      expect(find.text('Chưa tải được danh sách'), findsOneWidget);
      expect(find.text('Thử lại'), findsOneWidget);
    });

    testWidgets('shows the empty state when nothing is saved', (tester) async {
      await open(tester, FakeFavoritesSource());

      expect(find.text('Chưa lưu địa điểm nào'), findsOneWidget);
    });
  });

  group('VisitorPoiDetailPage', () {
    testWidgets('saves and removes the POI on the account', (tester) async {
      final favorites = FakeFavoritesSource();
      await tester.pumpWidget(
        MaterialApp(
          home: VisitorPoiDetailPage(
            poi: const VisitorPoi(id: 'pho', name: 'Phở 24'),
            favorites: favorites,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byTooltip('Lưu địa điểm'),
        120,
        scrollable: find
            .byWidgetPredicate(
              (widget) =>
                  widget is Scrollable &&
                  widget.axisDirection == AxisDirection.down,
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Lưu địa điểm'));
      await tester.pumpAndSettle();
      expect((await favorites.ids()).poiIds, {'pho'});

      await tester.scrollUntilVisible(
        find.byTooltip('Bỏ lưu địa điểm'),
        120,
        scrollable: find
            .byWidgetPredicate(
              (widget) =>
                  widget is Scrollable &&
                  widget.axisDirection == AxisDirection.down,
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Bỏ lưu địa điểm'));
      await tester.pumpAndSettle();
      expect((await favorites.ids()).poiIds, isEmpty);
    });

    testWidgets('a POI already saved opens with its heart on', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: VisitorPoiDetailPage(
            poi: const VisitorPoi(id: 'pho', name: 'Phở 24'),
            favorites: FakeFavoritesSource(pois: [_pho]),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Bỏ lưu địa điểm'), findsOneWidget);
    });
  });
}
