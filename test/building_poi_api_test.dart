import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_poi_source.dart';
import 'package:wayflo_mobile/features/staff/data/staff_source.dart';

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
        status: 'HIDDEN',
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
      await expectLater(
        source.update('b', 'p', {'poiName': 'X'}),
        throwsA(isA<PoiApiException>()),
      );
      await expectLater(
        source.setStatus('b', 'p', 'HIDDEN'),
        throwsA(isA<PoiApiException>()),
      );
      expect(calls.length, 1);
    },
  );
  test('Staff filters match BE query names and uses scoped detail', () async {
    final calls = <RequestOptions>[];
    final source = ApiBuildingPoiSource.staff(
      mockDio(
        (r) => r.path.endsWith('/pois')
            ? {
                'content': [poiJson()],
                'last': true,
                'totalElements': 1,
              }
            : poiJson(),
        calls,
      ),
    );
    await source.list(
      'b',
      keyword: ' Cửa hàng ',
      floorId: 'f',
      categoryId: 'c',
      status: 'HIDDEN',
    );
    expect(calls.single.path, '/api/v1/buildings/b/pois');
    expect(calls.single.queryParameters, {
      'page': 0,
      'size': 20,
      'keyword': 'Cửa hàng',
      'floorId': 'f',
      'categoryId': 'c',
      'displayStatus': 'HIDDEN',
    });
    final p = await source.detail('b', 'p');
    expect(calls.last.path, '/api/v1/buildings/b/pois/p');
    expect(p.hoursOn(1), [
      ['09:00', '22:00'],
    ]);
  });
  test(
    'PATCH sends only permitted information, status does not touch routes',
    () async {
      final calls = <RequestOptions>[];
      final source = ApiBuildingPoiSource.staff(
        mockDio(
          (r) => poiJson(
            status: r.path.endsWith('/display-status') ? 'HIDDEN' : 'VISIBLE',
          ),
          calls,
        ),
      );
      final changes = {
        'poiName': 'A',
        'description': 'New',
        'googleMapsUrl': 'https://maps.google.com',
        'openingHours': {
          'MONDAY': [
            ['18:00', '02:00'],
          ],
        },
      };
      await source.update('b', 'p', changes);
      await source.setStatus('b', 'p', 'HIDDEN');
      expect(calls.map((c) => c.method), ['PATCH', 'PATCH']);
      expect(calls.first.data, changes);
      expect(calls.last.path, '/api/v1/buildings/b/pois/p/display-status');
      expect(calls.last.data, {'displayStatus': 'HIDDEN'});
      await expectLater(
        source.update('b', 'p', {'floorId': 'other'}),
        throwsA(isA<PoiApiException>()),
      );
      expect(calls.length, 2);
    },
  );
  test(
    'Malformed and mismatched detail cannot be treated as successful update',
    () async {
      final calls = <RequestOptions>[];
      final wrong = ApiBuildingPoiSource.staff(
        mockDio((_) => poiJson(id: 'other'), calls),
      );
      await expectLater(
        wrong.detail('b', 'p'),
        throwsA(isA<PoiApiException>()),
      );
      final bad = ApiBuildingPoiSource.visitor(
        mockDio((_) => {'content': 'bad'}, calls),
      );
      await expectLater(bad.list('b'), throwsA(isA<PoiApiException>()));
    },
  );
  test(
    'Shift detail uses GET single shift and rejects another staff/building',
    () async {
      final calls = <RequestOptions>[];
      var staff = 'me';
      final source = ApiStaffSource(
        mockDio(
          (_) => {
            'shiftId': 'shift',
            'buildingId': 'b',
            'staffId': staff,
            'shiftName': 'MORNING',
            'startTime': '2026-10-12T01:00:00Z',
            'endTime': '2026-10-12T09:00:00Z',
            'status': 'IN_PROGRESS',
          },
          calls,
        ),
      );
      final shift = await source.detail(
        'shift',
        buildingId: 'b',
        staffId: 'me',
      );
      expect(calls.single.path, '/api/v1/shifts/shift');
      expect(shift.canComplete, true);
      staff = 'other';
      await expectLater(
        source.detail('shift', buildingId: 'b', staffId: 'me'),
        throwsA(isA<StaffApiException>()),
      );
    },
  );
  test(
    'Floor and category labels use published map and catalog, not owner-only floor API',
    () async {
      final calls = <RequestOptions>[];
      final source = ApiBuildingPoiSource.staff(
        mockDio(
          (r) => r.path.endsWith('/map')
              ? {
                  'floors': [
                    {
                      'floorId': 'f',
                      'floorName': 'Tầng 1',
                      'floorVersionId': 'v',
                    },
                  ],
                }
              : [
                  {'categoryId': 'c', 'name': 'Ẩm thực'},
                ],
          calls,
        ),
      );
      expect((await source.floors('b')).single.name, 'Tầng 1');
      expect((await source.categories()).single.name, 'Ẩm thực');
      expect(calls.map((c) => c.path), [
        '/api/v1/buildings/b/map',
        '/api/v1/poi-categories',
      ]);
    },
  );
}
