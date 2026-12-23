import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
import 'package:wayflo_mobile/features/building/data/models/building_review.dart';
import 'package:wayflo_mobile/features/building/data/models/poi_metadata.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/poi_gallery.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';
import 'support/fake_favorites_source.dart';

void main() {
  test(
    'Global POI roundtrip retains actual media and metadata without inventing location',
    () {
      final poi = VisitorPoi.fromJson({
        'poiId': 'p',
        'poiName': 'Shop',
        'floorId': 'floor-uuid',
        'images': ['https://example.com/1.jpg'],
        'brandName': 'Brand',
        'googleRating': '4.5',
        'googleReviewCount': 9,
      });
      final restored = VisitorPoi.fromJson(poi.toJson());
      expect(restored.metadata.images, ['https://example.com/1.jpg']);
      expect(restored.metadata.rating, 4.5);
      expect(restored.buildingId, isNull);
      expect(restored.locationLabel, 'Chưa cập nhật thông tin vị trí');
    },
  );
  testWidgets(
    'Gallery swipes real URLs and handles missing/failed images without overflow',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PoiGallery(
              images: [
                'https://example.com/1.jpg',
                'https://example.com/2.jpg',
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('1/2'), findsOneWidget);
      await tester.drag(find.byType(PageView), const Offset(-800, 0));
      await tester.pumpAndSettle();
      expect(find.text('2/2'), findsOneWidget);
      expect(
        tester
            .widgetList<AppImageThumbnail>(find.byType(AppImageThumbnail))
            .any((w) => w.url == 'https://example.com/2.jpg'),
        isTrue,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: PoiGallery(images: [])),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppImageThumbnail), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Metadata renders only server-provided brand and valid rating', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PoiMetadataLabel(
            metadata: PoiMetadata(
              brandName: 'Brand',
              rating: 4.5,
              reviewCount: 42,
            ),
          ),
        ),
      ),
    );
    expect(find.text('Brand · ★ 4.5 (42 đánh giá)'), findsOneWidget);
  });

  for (final embedded in [false, true]) {
    testWidgets('POI opens the tapped photo full screen (sheet=$embedded)', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
      addTearDown(tester.view.reset);

      Widget detail([ScrollController? scroll]) => VisitorPoiDetailPage(
        poi: const VisitorPoi(
          id: 'p',
          name: 'Nhà thuốc Long Châu',
          metadata: PoiMetadata(
            images: ['https://example.com/1.jpg', 'https://example.com/2.jpg'],
          ),
        ),
        sheetScrollController: scroll,
        favorites: FakeFavoritesSource(),
        initialReviews: const BuildingReviewCollection(
          items: [],
          isMock: false,
        ),
        onDirections: () async {},
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: TargetPlatform.iOS),
          home: embedded
              ? Scaffold(
                  body: DraggableScrollableSheet(
                    initialChildSize: 1,
                    builder: (_, scroll) => detail(scroll),
                  ),
                )
              : detail(),
        ),
      );
      await tester.pumpAndSettle();
      final strip = find.byKey(const ValueKey('poi-photo-strip'));
      await tester.ensureVisible(strip);
      await tester.pumpAndSettle();
      await tester.drag(strip, const Offset(-240, 0));
      await tester.pumpAndSettle();
      expect(find.text('Ảnh địa điểm'), findsNothing);

      final secondPhoto = find.bySemanticsLabel('Xem ảnh địa điểm 2');
      await tester.tap(secondPhoto);
      await tester.pumpAndSettle();
      expect(find.text('Ảnh địa điểm'), findsNothing);
      expect(find.text('2 / 2'), findsOneWidget);
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(find.byTooltip('Xem toàn màn hình'), findsNothing);
      await tester.drag(find.byType(PageView), const Offset(320, 0));
      await tester.pumpAndSettle();
      expect(find.text('1 / 2'), findsOneWidget);

      final photo = find.byType(InteractiveViewer);
      if (embedded) {
        await tester.tap(find.byTooltip('Đóng ảnh'));
      } else {
        final zoom = tester
            .widget<InteractiveViewer>(photo)
            .transformationController!;
        await tester.tap(photo);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(photo);
        await tester.pumpAndSettle();
        expect(zoom.value.getMaxScaleOnAxis(), greaterThan(1));
        await tester.timedDrag(
          photo,
          const Offset(0, 220),
          const Duration(milliseconds: 400),
        );
        await tester.pumpAndSettle();
        expect(find.text('1 / 2'), findsOneWidget);

        await tester.tap(photo);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(photo);
        await tester.pumpAndSettle();
        expect(zoom.value.getMaxScaleOnAxis(), 1);
        await tester.timedDrag(
          photo,
          const Offset(0, 220),
          const Duration(milliseconds: 400),
        );
      }
      await tester.pumpAndSettle();
      expect(secondPhoto.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
