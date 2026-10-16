import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
import 'package:wayflo_mobile/features/building/data/models/poi_metadata.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/poi_gallery.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';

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
}
