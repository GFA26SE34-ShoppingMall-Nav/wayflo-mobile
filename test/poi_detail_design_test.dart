import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/poi_preview_content.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';
import 'package:wayflo_mobile/features/building/data/models/building_review.dart';
import 'package:wayflo_mobile/features/building/data/models/poi_metadata.dart';
import 'support/fake_favorites_source.dart';

void main() {
  testWidgets('hero dots appear only when there are multiple images', (
    tester,
  ) async {
    Future<void> showImages(List<String> images) async {
      await tester.pumpWidget(
        MaterialApp(
          home: VisitorPoiDetailPage(
            poi: VisitorPoi(
              id: 'gallery',
              name: 'Gian hàng',
              metadata: PoiMetadata(images: images),
            ),
            favorites: FakeFavoritesSource(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await showImages(const []);
    expect(find.byKey(const ValueKey('poi-hero-dots')), findsNothing);
    await showImages(const ['https://example.com/one.jpg']);
    expect(find.byKey(const ValueKey('poi-hero-dots')), findsNothing);
    await showImages(const [
      'https://example.com/one.jpg',
      'https://example.com/two.jpg',
    ]);
    expect(find.byKey(const ValueKey('poi-hero-dots')), findsOneWidget);
  });
  setUpAll(() async {
    final font = FontLoader('Geist');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/Geist-$weight.ttf'));
    }
    await font.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final large in [false, true]) {
    testWidgets('POI gallery and sample reviews are usable large=$large', (
      t,
    ) async {
      t.view.physicalSize = large ? const Size(320, 640) : const Size(393, 850);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final boundary = GlobalKey();
      await t.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(large ? 2 : 1)),
            child: child!,
          ),
          home: RepaintBoundary(
            key: boundary,
            child: VisitorPoiDetailPage(
              poi: const VisitorPoi(
                id: 'sample',
                name: 'Cà phê Trung Nguyên',
                categoryName: 'Cà phê',
                buildingName: 'Wayflo Demo Mall',
                floorName: 'Second Floor',
              ),
              favorites: FakeFavoritesSource(),
              initialReviews: BuildingReviewCollection.preview,
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byType(PoiDetailGallery), findsNothing);
      expect(find.textContaining('Ảnh minh họa'), findsNothing);
      if (large) {
        await t.scrollUntilVisible(find.text('Cà phê Trung Nguyên'), 100,
          scrollable: find.descendant(of: find.byKey(const ValueKey('poi-detail-scroll')), matching: find.byType(Scrollable)).first);
      }
      expect(find.text('Cà phê Trung Nguyên'), findsOneWidget);
      if (large) {
        await t.scrollUntilVisible(
          find.text('Wayflo Demo Mall · Tầng 2'),
          100,
          scrollable: find
              .descendant(
                of: find.byKey(const ValueKey('poi-detail-scroll')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
      }
      expect(find.text('Wayflo Demo Mall · Tầng 2'), findsOneWidget);
      expect(find.text('Vị trí'), findsNothing);
      expect(find.text('Danh mục'), findsNothing);
      expect(find.byType(PoiDetailRating), findsOneWidget);
      await t.scrollUntilVisible(
        find.text('Chỉ đường'),
        100,
        scrollable: find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .first,
      );
      final map = t.widget<FilledButton>(
        find.byWidgetPredicate((w) => w is FilledButton).first,
      );
      expect(map.onPressed, isNull);
      if (!large && const bool.fromEnvironment('CAPTURE_POI')) {
        await t.runAsync(() async {
          final context = boundary.currentContext!;
          for (final image in t.widgetList<Image>(find.byType(Image))) {
            await precacheImage(image.image, context);
          }
        });
        await t.pumpAndSettle();
        await t.runAsync(() async {
          final image =
              await (boundary.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(
            'build/poi-detail-v2-preview.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
      await t.ensureVisible(find.byTooltip('Tùy chọn địa điểm'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Tùy chọn địa điểm'));
      await t.pumpAndSettle();
      expect(find.text('Báo cáo sự cố'), findsOneWidget);
      await t.tap(find.text('Báo cáo sự cố'));
      await t.pumpAndSettle();
      expect(find.text('Báo cáo sự cố'), findsOneWidget);
      expect(t.takeException(), isNull);
      if (!large && const bool.fromEnvironment('CAPTURE_POI')) {
        await t.runAsync(() async {
          final frame = await t
              .renderObject<RenderRepaintBoundary>(
                find.byType(RepaintBoundary).first,
              )
              .toImage(pixelRatio: 2);
          final bytes = await frame.toByteData(format: ui.ImageByteFormat.png);
          await File(
            'build/poi-report-menu-flutter.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          frame.dispose();
        });
      }
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      final reviewsLink = find.byKey(const ValueKey('all-building-reviews'));
      await t.scrollUntilVisible(
        reviewsLink,
        180,
        scrollable: find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .first,
      );
      await t.ensureVisible(reviewsLink);
      await t.pumpAndSettle();
      if (!large && const bool.fromEnvironment('CAPTURE_POI')) {
        await t.scrollUntilVisible(find.byType(PoiReviewTile), 150);
        await t.ensureVisible(find.byType(PoiReviewTile));
        await t.pumpAndSettle();
        await t.runAsync(() async {
          for (final image in t.widgetList<Image>(find.byType(Image))) {
            await precacheImage(image.image, boundary.currentContext!);
          }
        });
        await t.pumpAndSettle();
        await t.runAsync(() async {
          final frame =
              await (boundary.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage(pixelRatio: 2);
          final bytes = await frame.toByteData(format: ui.ImageByteFormat.png);
          await File(
            'build/poi-reviews-v2-preview.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          frame.dispose();
        });
        await t.ensureVisible(reviewsLink);
        await t.pumpAndSettle();
      }
      if (!large) {
        await t.tap(reviewsLink);
        await t.pumpAndSettle();
        expect(find.textContaining('Chưa phải đánh giá thật'), findsOneWidget);
        await t.scrollUntilVisible(
          find.text('Thu Nguyễn'),
          160,
          scrollable: find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .last,
        );
        expect(find.text('Thu Nguyễn'), findsOneWidget);
      }
      expect(t.takeException(), isNull);
    });
  }
  test('sample fixtures remain explicit and category-aware', () {
    const cafe = PoiPreviewContent('Cà phê');
    const fashion = PoiPreviewContent('Thời trang');
    expect(cafe.photos.every((p) => p.isMock), isTrue);
    expect(cafe.photos.length, 3);
    expect(cafe.photos.first.source, contains('interior'));
    expect(cafe.photos[1].source, contains('iced-coffee'));
    expect(cafe.photos.any((p) => p.source.contains('atrium')), isFalse);
    expect(fashion.photos.first.source, contains('fashion'));
    expect(cafe.reviews.length, 2);
  });
}
