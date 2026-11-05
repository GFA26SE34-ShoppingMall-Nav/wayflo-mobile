import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_poi_source.dart';

Map<String, dynamic> poiJson({String id = 'p', String status = 'VISIBLE'}) => {
  'poiId': id,
  'poiName': 'Cửa hàng A',
  'floorId': 'f',
  'spaceId': 's',
  'categoryId': 'c',
  'displayStatus': status,
  'placed': true,
  'openingHours': {
    'MONDAY': [
      ['09:00', '22:00'],
    ],
  },
};
Dio mockDio(
  Object? Function(RequestOptions) response,
  List<RequestOptions> calls,
) => Dio()
  ..interceptors.add(
    InterceptorsWrapper(
      onRequest: (r, h) {
        calls.add(r);
        h.resolve(
          Response(
            requestOptions: r,
            data: {'success': true, 'data': response(r)},
          ),
        );
      },
    ),
  );
void main() {
  test(
    'Visitor reads scoped detail with gallery, brand and Google rating',
    () async {
      final calls = <RequestOptions>[];
      final source = ApiBuildingPoiSource.visitor(
        mockDio(
          (_) => {
            ...poiJson(),
            'images': [
              ' https://example.com/one.jpg ',
              '',
              'file:///bad',
              'https://example.com/two.jpg',
              'https://example.com/one.jpg',
            ],
            'brandId': 'brand',
            'brandName': 'Brand',
            'googleRating': 4.5,
            'googleReviewCount': 42,
          },
          calls,
        ),
      );
      final poi = await source.detail('b', 'p');
      expect(calls.single.path, '/api/v1/buildings/b/pois/p');
      expect(calls.single.method, 'GET');
      expect(poi.metadata.images, [
        'https://example.com/one.jpg',
        'https://example.com/two.jpg',
      ]);
      expect(poi.metadata.brandName, 'Brand');
      expect(poi.metadata.rating, 4.5);
      expect(poi.metadata.reviewCount, 42);
    },
  );
  test(
    'Visitor sends allowed server filters and pagination, never hidden status or writes',
    () async {
      final calls = <RequestOptions>[];
      final source = ApiBuildingPoiSource.visitor(
        mockDio(
          (_) => {
            'content': [poiJson()],
            'last': false,
            'totalElements': 23,
          },
          calls,
        ),
      );
      final page = await source.list(
        'b',
        page: 1,
        size: 8,
        keyword: ' Cửa hàng ',
        floorId: 'f',
        categoryId: 'c',
      );
      expect(calls.single.path, '/api/v1/buildings/b/pois');
      expect(calls.single.queryParameters, {
        'page': 1,
        'size': 8,
        'keyword': 'Cửa hàng',
        'floorId': 'f',
        'categoryId': 'c',
      });
      expect(page.hasMore, true);
      expect(page.total, 23);
      expect(calls.length, 1);
    },
  );
}
