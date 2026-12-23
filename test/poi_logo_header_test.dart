import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_network_image.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/building/data/models/building_review.dart';
import 'package:wayflo_mobile/features/building/data/models/poi_metadata.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';
import 'support/fake_favorites_source.dart';

void main() {
  test(
    'API logo stays separate from gallery and survives model round trip',
    () {
      final json = <String, dynamic>{
        'poiId': 'p',
        'poiName': 'Lotteria',
        'logoUrl': 'https://example.com/logo.png',
        'brandId': 'brand',
        'images': ['https://example.com/store.jpg'],
      };
      final poi = VisitorPoi.fromJson(json);
      expect(poi.metadata.logoUrl, 'https://example.com/logo.png');
      expect(poi.metadata.images, ['https://example.com/store.jpg']);
      expect(
        VisitorPoi.fromJson(poi.toJson()).metadata.logoUrl,
        poi.metadata.logoUrl,
      );
      expect(PoiDetail.fromJson(json).logoUrl, poi.metadata.logoUrl);
      expect(PoiDetail.fromJson(json).brandId, 'brand');
      expect(
        PoiMetadata.fromJson({'logoUrl': 'javascript:invalid'}).logoUrl,
        isNull,
      );
    },
  );
  test('brand API provides logo when POI DTO only carries brand ID', () async {
    final dio = Dio();
    addTearDown(dio.close);
    var calls = 0;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (r, h) {
          calls++;
          expect(r.path, '/api/v1/brands/brand');
          h.resolve(
            Response(
              requestOptions: r,
              data: {
                'success': true,
                'data': {'logoUrl': 'https://example.com/brand.png'},
              },
            ),
          );
        },
      ),
    );
    final source = VisitorPoiSource(dio);
    expect(
      await source.logoFor(
        const VisitorPoi(
          id: 'p',
          name: 'POI',
          metadata: PoiMetadata(brandId: 'brand'),
        ),
      ),
      'https://example.com/brand.png',
    );
    expect(
      await source.logoFor(
        const VisitorPoi(
          id: 'p',
          name: 'POI',
          metadata: PoiMetadata(logoUrl: 'https://example.com/direct.png'),
        ),
      ),
      'https://example.com/direct.png',
    );
    expect(calls, 1);
  });
  for (final scale in [1.0, 2.0]) {
    testWidgets('compact and expanded POI share header geometry scale=$scale', (
      t,
    ) async {
      t.view.physicalSize = const Size(393, 850);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      Future<void> show(double height) async {
        await t.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: SizedBox(
                  height: height,
                  child: VisitorPoiDetailPage(
                    poi: const VisitorPoi(
                      id: 'p',
                      name: 'Lotteria',
                      buildingName: 'Demo Mall',
                      floorName: 'Tầng 2',
                      metadata: PoiMetadata(
                        logoUrl: 'https://example.com/logo.png',
                        images: ['https://example.com/store.jpg'],
                      ),
                    ),
                    sheetScrollController: scroll,
                    favorites: FakeFavoritesSource(),
                    initialReviews: const BuildingReviewCollection(
                      items: [],
                      isMock: false,
                    ),
                    onDirections: () async {},
                  ),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
      }

      await show(450);
      final logo = find.byKey(const ValueKey('poi-brand-logo'));
      final compactTitle =
          t.getTopLeft(find.text('Lotteria')) - t.getTopLeft(logo);
      final location = find.text('Demo Mall · Tầng 2');
      final compactLocationX = t.getTopLeft(location).dx;
      final compactLogoX = t.getTopLeft(logo).dx;
      expect(t.getSize(logo), const Size(40, 40));
      final logoImage = t.widget<Image>(
        find.descendant(of: logo, matching: find.byType(Image)),
      );
      final logoSource = t.widget<WayFloNetworkImage>(
        find.descendant(of: logo, matching: find.byType(WayFloNetworkImage)),
      );
      expect(logoSource.url, 'https://example.com/logo.png');
      expect(logoImage.fit, BoxFit.contain);
      await show(850);
      expect(
        t.getTopLeft(find.text('Lotteria')) - t.getTopLeft(logo),
        compactTitle,
      );
      expect(t.getTopLeft(location).dx, compactLocationX);
      expect(t.getTopLeft(location).dy, greaterThan(t.getBottomLeft(logo).dy));
      expect(t.getTopLeft(logo).dx, compactLogoX);
      expect(t.takeException(), isNull);
    });
  }
}
