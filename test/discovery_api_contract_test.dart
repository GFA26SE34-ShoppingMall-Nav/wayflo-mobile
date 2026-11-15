import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/search/data/search_source.dart';
import 'package:wayflo_mobile/features/favorites/data/favorites_source.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';
import 'support/fake_favorites_source.dart';

void main() {
  test(
    'Search/favorites reject malformed reads rather than showing an empty list',
    () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (r, h) {
            h.resolve(
              Response(
                requestOptions: r,
                statusCode: 200,
                data: {'success': true, 'data': null},
              ),
            );
          },
        ),
      );
      await expectLater(
        ApiSearchSource(dio).recent(),
        throwsA(isA<AppException>()),
      );
      await expectLater(
        ApiFavoritesSource(dio).list(),
        throwsA(isA<AppException>()),
      );
      await expectLater(
        ApiFavoritesSource(dio).ids(),
        throwsA(isA<AppException>()),
      );
      dio.close();
    },
  );

  test(
    'HTML responses cannot report successful favorite/history writes',
    () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (r, h) {
            h.resolve(
              Response(
                requestOptions: r,
                statusCode: 200,
                data: '<html>gateway</html>',
              ),
            );
          },
        ),
      );
      await expectLater(
        ApiFavoritesSource(dio).setPoi('p', true),
        throwsA(isA<AppException>()),
      );
      await expectLater(
        ApiSearchSource(dio).clearRecent(),
        throwsA(isA<AppException>()),
      );
      dio.close();
    },
  );

  test('Real 204 writes with no response body are successful', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (r, h) {
          h.resolve(Response(requestOptions: r, statusCode: 204));
        },
      ),
    );
    await ApiFavoritesSource(dio).setBuilding('b', true);
    await ApiFavoritesSource(dio).setPoi('p', false);
    await ApiSearchSource(dio).hideRecent('ca phe');
    dio.close();
  });

  test(
    'POI detail hydrates images, hours and category using the scoped API',
    () async {
      final paths = <String>[];
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (r, h) {
            paths.add(r.path);
            h.resolve(
              Response(
                requestOptions: r,
                data: {
                  'success': true,
                  'data': r.path.endsWith('poi-categories')
                      ? [
                          {'categoryId': 'coffee', 'name': 'Cà phê'},
                        ]
                      : {
                          'poiId': 'p',
                          'poiName': 'Cà phê mới',
                          'categoryId': 'coffee',
                          'description': 'Mô tả từ chi tiết',
                          'spaceId': 's',
                          'floorId': 'f',
                          'placed': true,
                          'openingHours': {
                            'MONDAY': [
                              ['09:00', '22:00'],
                            ],
                          },
                          'images': ['https://example.com/shop.png'],
                          'googleRating': 4.5,
                        },
                },
              ),
            );
          },
        ),
      );
      final poi = await VisitorPoiSource(dio).detail(
        const VisitorPoi(
          id: 'p',
          name: 'Tóm tắt',
          buildingId: 'b',
          buildingName: 'Mall',
        ),
      );
      expect(paths.first, '/api/v1/buildings/b/pois/p');
      expect(poi.name, 'Cà phê mới');
      expect(poi.buildingId, 'b');
      expect(poi.buildingName, 'Mall');
      expect(poi.metadata.images, ['https://example.com/shop.png']);
      expect(poi.openingHours['MONDAY'], [
        ['09:00', '22:00'],
      ]);
      expect(poi.categoryName, 'Cà phê');
      dio.close();
    },
  );

  testWidgets('POI page displays fetched detail instead of search summary', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: VisitorPoiDetailPage(
          poi: const VisitorPoi(id: 'p', name: 'Tên cũ', buildingId: 'b'),
          favorites: FakeFavoritesSource(),
          detailLoader: (_) async => const VisitorPoi(
            id: 'p',
            name: 'Tên mới',
            description: 'Mô tả đầy đủ',
            buildingId: 'b',
            categoryName: 'Cà phê',
            openingHours: {
              'MONDAY': [
                ['09:00', '22:00'],
              ],
            },
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Tên mới'), findsOneWidget);
    expect(find.text('Tên cũ'), findsNothing);
    await t.scrollUntilVisible(find.text('Thứ Hai: 09:00 – 22:00'), 200);
    expect(find.text('Thứ Hai: 09:00 – 22:00'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Mô tả đầy đủ'), 150);
    expect(find.text('Mô tả đầy đủ'), findsOneWidget);
  });
}
