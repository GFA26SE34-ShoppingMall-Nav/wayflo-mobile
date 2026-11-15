import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_poi_source.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_offer.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_offer_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_discovery_pages.dart';
import 'package:wayflo_mobile/features/visitor/presentation/offer_detail_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_offer_poi_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';

const building = BuildingModel(
  id: 'b',
  name: 'Tòa nhà',
  address: '',
  latitude: null,
  longitude: null,
);
const offer = VisitorOffer(
  id: 'promo',
  title: 'Ưu đãi cà phê',
  description: 'Nội dung công bố',
  merchantName: 'Cửa hàng',
  buildingName: 'Tòa nhà',
  terms: '',
  buildingId: 'b',
  poiId: 'p',
  floorName: 'L2',
  isOngoing: true,
);

Map<String, Object?> payload() => {
  'promotionId': 'promo',
  'title': 'Ưu đãi cà phê',
  'description': 'Công bố',
  'bannerUrl': 'https://example.com/banner.jpg',
  'phase': 'ONGOING',
  'startTime': '2026-10-17T01:00:00Z',
  'endTime': '2026-11-17T01:00:00Z',
  'pois': [
    {
      'poiId': 'p',
      'poiName': 'Cửa hàng',
      'floorId': 'f',
      'floorName': 'L2',
      'buildingId': 'b',
      'buildingName': 'Tòa nhà',
    },
  ],
};

class FakeOffers implements VisitorOfferSource {
  final failed = <String>{};
  final calls = <String>[];
  @override
  Future<List<VisitorOffer>> live(BuildingModel b) async {
    calls.add(b.id);
    if (failed.contains(b.id)) throw const NetworkException();
    return [offer];
  }
}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  test(
    'visitor feed uses promotions/live, optional POI filter and actual fields only',
    () async {
      RequestOptions? request;
      final dio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (r, h) {
              request = r;
              h.resolve(
                Response(
                  requestOptions: r,
                  data: {
                    'success': true,
                    'data': {
                      'content': [
                        payload(),
                        {
                          ...payload(),
                          'promotionId': 'ended',
                          'phase': 'ENDED',
                        },
                      ],
                      'last': true,
                    },
                  },
                ),
              );
            },
          ),
        );
      final result = await ApiVisitorOfferSource(
        dio,
      ).live(building, poiId: 'p');
      expect(request!.path, '/api/v1/promotions/live');
      expect(request!.queryParameters['buildingId'], 'b');
      expect(request!.queryParameters['poiId'], 'p');
      expect(result, hasLength(1));
      final p = result.single;
      expect(p.buildingId, 'b');
      expect(p.poiId, 'p');
      expect(p.floorName, 'L2');
      expect(p.bannerUrl, 'https://example.com/banner.jpg');
      expect(p.validityLabel, contains('17/10/2026'));
      expect(p.isOngoing, isTrue);
      expect(p.isDemo, isFalse);
      expect(p.terms, isEmpty);
      expect(p.benefitLabel, isNull);
    },
  );

  test('global offer feed and counts use optimized endpoints', () async {
    final calls = <RequestOptions>[];
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (r, h) {
            calls.add(r);
            final data = r.path.endsWith('/counts')
                ? {'p': 3, 'p2': 0}
                : {
                    'content': [payload()],
                    'totalElements': 1,
                  };
            h.resolve(
              Response(
                requestOptions: r,
                data: {'success': true, 'data': data},
              ),
            );
          },
        ),
      );
    final source = ApiVisitorOfferSource(dio);
    final feed = await source.feed(
      [building],
      query: 'ca phe',
      page: 1,
      size: 8,
    );
    final counts = await source.counts(['p', 'p2']);
    expect(feed.offers.single.buildingId, 'b');
    expect(calls.first.path, '/api/v1/promotions/live');
    expect(calls.first.queryParameters['q'], 'ca phe');
    expect(calls.first.queryParameters['page'], 1);
    expect(calls.first.queryParameters['size'], 8);
    expect(calls.last.path, '/api/v1/promotions/counts');
    expect(calls.last.queryParameters['poiIds'], 'p,p2');
    expect(counts, {'p': 3, 'p2': 0});
  });

  for (final data in <Object?>[
    null,
    {},
    {'success': false, 'data': []},
    {
      'success': true,
      'data': [{}],
    },
    {
      'success': true,
      'data': [null],
    },
    {
      'success': true,
      'data': [
        {...payload(), 'pois': <Object?>[]},
      ],
    },
    {
      'success': true,
      'data': [
        {...payload(), 'endTime': 'invalid'},
      ],
    },
  ]) {
    test(
      'malformed promotion payload is an error, not an empty success: $data',
      () async {
        final dio = Dio()
          ..interceptors.add(
            InterceptorsWrapper(
              onRequest: (r, h) {
                h.resolve(Response(requestOptions: r, data: data));
              },
            ),
          );
        await expectLater(
          ApiVisitorOfferSource(dio).live(building),
          throwsA(isA<ServerException>()),
        );
      },
    );
  }
  test(
    'multi-building feed deduplicates and retains partial success',
    () async {
      final source = FakeOffers()..failed.add('bad');
      final feed = await loadVisitorOfferFeed(source, [
        building,
        building,
        const BuildingModel(
          id: 'bad',
          name: 'Bad',
          address: '',
          latitude: null,
          longitude: null,
        ),
      ]);
      expect(source.calls, ['b', 'bad']);
      expect(feed.offers.single.id, 'promo');
      expect(feed.failedBuildings.single.id, 'bad');
    },
  );

  testWidgets(
    'live offers retry, filter without accents, open real detail without fake terms',
    (t) async {
      final source = FakeOffers()..failed.add('b');
      await t.pumpWidget(
        MaterialApp(
          home: VisitorOffersPage(
            live: true,
            source: source,
            buildingLoader: () async => [building],
            onExplore: () {},
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Không thể tải ưu đãi'), findsOneWidget);
      source.failed.clear();
      await t.tap(find.text('Thử lại'));
      await t.pumpAndSettle();
      expect(find.text(offer.title), findsOneWidget);
      await t.enterText(find.byType(TextField), 'ca phe');
      await t.pumpAndSettle();
      expect(find.text(offer.title), findsOneWidget);
      await t.tap(find.text('Sắp diễn ra'));
      await t.pumpAndSettle();
      expect(find.text('Chưa có ưu đãi'), findsOneWidget);
      await t.tap(find.text('Tất cả'));
      await t.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pumpAndSettle();
      await t.ensureVisible(find.text(offer.title));
      await t.pumpAndSettle();
      await t.tap(find.text(offer.title));
      await t.pumpAndSettle();
      expect(find.byType(OfferDetailPage), findsOneWidget);
      await t.scrollUntilVisible(
        find.text('Nội dung công bố'),
        160,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Nội dung công bố'), findsOneWidget);
      expect(find.text('Điều kiện áp dụng'), findsNothing);
      expect(find.text('Xem cửa hàng'), findsNothing);
      expect(find.widgetWithText(ListTile, offer.merchantName), findsOneWidget);
      expect(find.text('Chỉ đường đến cửa hàng'), findsOneWidget);
      expect(find.text('Đổi ưu đãi'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'offer gallery shows dots only for multiple photos and tracks swipes',
    (t) async {
      Future<void> show(List<String> images, {String? banner}) async {
        await t.pumpWidget(
          MaterialApp(
            home: OfferDetailPage(
              offer: VisitorOffer(
                id: 'offer-gallery',
                title: 'Ưu đãi thử nghiệm',
                description: '',
                merchantName: 'Cửa hàng',
                buildingName: 'Tòa nhà',
                terms: '',
                bannerUrl: banner,
                imageUrls: images,
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
      }

      const first = 'https://example.com/one.jpg';
      const second = 'https://example.com/two.jpg';
      const third = 'https://example.com/three.jpg';
      final dots = find.byKey(const ValueKey('offer-photo-dots'));
      final carousel = find.byKey(const ValueKey('offer-photo-carousel'));
      await show([]);
      expect(dots, findsNothing);
      await show([first, ' '], banner: first);
      expect(dots, findsNothing);
      await show([second, third], banner: first);
      expect(dots, findsOneWidget);
      double dotWidth(int index) =>
          t.getSize(find.byKey(ValueKey('offer-photo-dot-$index'))).width;
      expect(dotWidth(0), greaterThan(dotWidth(1)));
      final dragDistance = t.getSize(carousel).width * .65;
      for (final page in [2, 3]) {
        await t.drag(carousel, Offset(-dragDistance, 0));
        await t.pumpAndSettle();
        expect(dotWidth(page - 1), greaterThan(dotWidth(page - 2)));
      }
      await t.drag(carousel, Offset(dragDistance, 0));
      await t.pumpAndSettle();
      expect(dotWidth(1), greaterThan(dotWidth(2)));
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('empty live buildings never use demo offers', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: VisitorOffersPage(
          live: true,
          source: FakeOffers(),
          buildingLoader: () async => [],
          onExplore: () {},
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Chưa có ưu đãi'), findsOneWidget);
    expect(find.text(visitorDemoOffers.first.title), findsNothing);
  });

  for (final placed in [false, true]) {
    testWidgets(
      'offer place preserves route placement and disables unplaced POI: $placed',
      (t) async {
        final globalDio = AppDependencies.dioClient.dio;
        final previous = globalDio.interceptors.toList();
        globalDio.interceptors
          ..clear(keepImplyContentTypeInterceptor: false)
          ..add(
            InterceptorsWrapper(
              onRequest: (r, h) => h.resolve(
                Response(
                  requestOptions: r,
                  data: {
                    'success': true,
                    'data': {'poiIds': [], 'buildingIds': []},
                  },
                ),
              ),
            ),
          );
        addTearDown(() {
          globalDio.interceptors
            ..clear(keepImplyContentTypeInterceptor: false)
            ..addAll(previous);
        });
        final paths = <String>[];
        final dio = Dio()
          ..interceptors.add(
            InterceptorsWrapper(
              onRequest: (r, h) {
                paths.add(r.path);
                h.resolve(
                  Response(
                    requestOptions: r,
                    data: {
                      'success': true,
                      'data': {
                        'poiId': 'p',
                        'poiName': 'Cửa hàng thật',
                        'floorId': 'f',
                        'spaceId': placed ? 'space' : null,
                        'placed': placed,
                        'openingHours': {},
                      },
                    },
                  ),
                );
              },
            ),
          );
        await t.pumpWidget(
          MaterialApp(
            home: VisitorOfferPoiPage(
              offer: offer,
              source: ApiBuildingPoiSource.visitor(dio),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(paths, ['/api/v1/buildings/b/pois/p']);
        final page = t.widget<VisitorPoiDetailPage>(
          find.byType(VisitorPoiDetailPage),
        );
        expect(page.poi.spaceId, placed ? 'space' : null);
        expect(page.poi.buildingId, 'b');
        expect(page.poi.floorName, 'L2');
        expect(page.poi.placed, placed);
        final mapButton = find.ancestor(
          of: find.text('Chỉ đường'),
          matching: find.byWidgetPredicate((widget) => widget is FilledButton),
        );
        expect(mapButton.hitTestable(), findsOneWidget);
        expect(
          t.widget<FilledButton>(mapButton).onPressed,
          placed ? isNotNull : isNull,
        );
        expect(t.takeException(), isNull);
      },
    );
  }
}
