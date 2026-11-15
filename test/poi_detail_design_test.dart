import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/core/widgets/approved_entry_background.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_reviews_section.dart';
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
  testWidgets('POI reveals content only after feeds and preview settle', (
    tester,
  ) async {
    final feeds = Completer<void>();
    final preview = Completer<String?>();
    final dio = AppDependencies.dioClient.dio;
    final interceptor = InterceptorsWrapper(
      onRequest: (request, handler) {
        if (request.path.endsWith('/live')) {
          unawaited(
            feeds.future.then(
              (_) => handler.resolve(
                Response(
                  requestOptions: request,
                  data: {'success': true, 'data': <Object>[]},
                ),
              ),
            ),
          );
        } else {
          handler.reject(DioException(requestOptions: request));
        }
      },
    );
    dio.interceptors.insert(0, interceptor);
    addTearDown(() => dio.interceptors.remove(interceptor));
    const poi = VisitorPoi(
      id: 'p',
      buildingId: 'b',
      name: 'Pizza',
      placed: true,
      spaceId: 's',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: VisitorPoiDetailPage(
          poi: poi,
          detailLoader: (_) async => poi,
          initialReviews: const BuildingReviewCollection(
            items: [],
            isMock: false,
          ),
          previewPhoto: preview.future,
          favorites: FakeFavoritesSource(),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('poi-detail-loading')), findsOneWidget);
    expect(find.text('Pizza'), findsNothing);
    expect(find.text('Chỉ đường'), findsNothing);
    feeds.complete();
    await tester.pump();
    expect(find.text('Pizza'), findsNothing);
    preview.complete(null);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('poi-detail-loading')), findsNothing);
    expect(find.text('Pizza'), findsOneWidget);
    expect(find.text('Chỉ đường'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('POI route uses a dedicated loading screen until ready', (
    tester,
  ) async {
    final detail = Completer<VisitorPoi>();
    const summary = VisitorPoi(
      id: 'p',
      name: 'Pizza',
      buildingName: 'Demo Mall',
      floorName: 'Third Floor',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => VisitorPoiDetailPage(
                    poi: summary,
                    detailLoader: (_) => detail.future,
                    favorites: FakeFavoritesSource(),
                  ),
                ),
              ),
              child: const Text('Mở POI'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mở POI'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ApprovedEntryBackground), findsOneWidget);
    expect(find.byTooltip('Quay lại').hitTestable(), findsOneWidget);
    expect(find.text('Pizza'), findsNothing);
    expect(find.textContaining('Demo Mall'), findsNothing);
    expect(find.text('Chỉ đường'), findsNothing);
    expect(
      find.widgetWithText(WayFloLoading, 'Đang tải địa điểm…'),
      findsOneWidget,
    );
    expect(find.text('Chưa có ảnh'), findsNothing);
    expect(find.text('Chưa có mô tả địa điểm.'), findsNothing);

    detail.complete(summary);
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(WayFloLoading, 'Đang tải địa điểm…'),
      findsNothing,
    );
    expect(find.text('Pizza'), findsOneWidget);
    expect(find.text('Chỉ đường'), findsOneWidget);
    expect(find.text('Chưa có ảnh'), findsOneWidget);
    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();
    expect(find.text('Mở POI'), findsOneWidget);
  });

  testWidgets('POI mockup keeps actions and collapsed header while scrolling', (
    t,
  ) async {
    t.view.physicalSize = const Size(393, 850);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final dio = AppDependencies.dioClient.dio;
    final interceptor = InterceptorsWrapper(
      onRequest: (request, handler) {
        if (request.path.endsWith('/live')) {
          handler.resolve(
            Response(
              requestOptions: request,
              data: {'success': true, 'data': <Object>[]},
            ),
          );
        } else {
          handler.reject(DioException(requestOptions: request));
        }
      },
    );
    dio.interceptors.insert(0, interceptor);
    addTearDown(() => dio.interceptors.remove(interceptor));
    const poi = VisitorPoi(
      id: 'p',
      buildingId: 'b',
      name: 'sổ ta bút',
      buildingName: 'Wayflo Demo Mall',
      floorName: 'Ground Floor',
      description:
          'Không gian cà phê ấm cúng, phù hợp gặp gỡ và làm việc. Bạn có thể nghỉ chân, trò chuyện và tận hưởng không gian tại đây.',
      placed: true,
      spaceId: 'space',
    );
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: RepaintBoundary(
          key: const ValueKey('poi-mockup-preview'),
          child: VisitorPoiDetailPage(
            poi: poi,
            detailLoader: (_) async => poi,
            favorites: FakeFavoritesSource(),
            initialReviews: const BuildingReviewCollection(
              items: [],
              isMock: false,
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Chưa có ảnh'), findsOneWidget);
    expect(find.byTooltip('Chia sẻ địa điểm').hitTestable(), findsOneWidget);
    Future<void> capture(String name) async {
      if (!const bool.fromEnvironment('CAPTURE_POI')) return;
      final boundary = t.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('poi-mockup-preview')),
      );
      await t.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File('build/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    await capture('poi-detail-mockup');
    await t.scrollUntilVisible(
      find.text('Đánh giá địa điểm này'),
      160,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('poi-detail-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('poi-collapsed-header')), findsOneWidget);
    expect(find.text('Chưa có ưu đãi'), findsOneWidget);
    expect(find.text('Chưa có sự kiện'), findsOneWidget);
    expect(find.byTooltip('1 sao').hitTestable(), findsOneWidget);
    await capture('poi-detail-reviews-mockup');
    expect(t.takeException(), isNull);
  });
  testWidgets('POI photo strip scrolls horizontally when it has more photos', (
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
    expect(find.text('Chưa có ảnh'), findsOneWidget);
    await showImages(const ['https://example.com/one.jpg']);
    final strip = find.byKey(const ValueKey('poi-photo-strip'));
    final scrollable = find.descendant(
      of: strip,
      matching: find.byType(Scrollable),
    );
    expect(
      tester.state<ScrollableState>(scrollable).position.maxScrollExtent,
      0,
    );
    await showImages(const [
      'https://example.com/one.jpg',
      'https://example.com/two.jpg',
    ]);
    expect(
      tester.state<ScrollableState>(scrollable).position.maxScrollExtent,
      greaterThan(0),
    );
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
          theme: AppTheme.light,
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
        await t.scrollUntilVisible(
          find.text('Cà phê Trung Nguyên'),
          100,
          scrollable: find
              .descendant(
                of: find.byKey(const ValueKey('poi-detail-scroll')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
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
        await t.scrollUntilVisible(
          find.byType(BuildingReviewTile).first,
          150,
          scrollable: find
              .descendant(
                of: find.byKey(const ValueKey('poi-detail-scroll')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await t.ensureVisible(find.byType(BuildingReviewTile).first);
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
