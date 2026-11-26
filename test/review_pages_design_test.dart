import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_network_image.dart';
import 'package:wayflo_mobile/features/reviews/presentation/visitor_review_pages.dart';
import 'visitor_reviews_flow_test.dart' as fixtures;

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Geist',
    )..addFont(rootBundle.load('assets/fonts/Geist-Regular.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final detail in [false, true]) {
    for (final config in [
      (const Size(393, 852), 1.0),
      (const Size(320, 640), 2.0),
      (const Size(740, 360), 1.3),
    ]) {
      testWidgets(
        '${detail ? 'detail' : 'list'} fits ${config.$1} scale ${config.$2}',
        (t) async {
          t.view.physicalSize = config.$1;
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.resetPhysicalSize);
          addTearDown(t.view.resetDevicePixelRatio);
          final review = <String, dynamic>{
            ...fixtures.review,
            'poiName': 'Uniqlo',
            'buildingName': 'WayFlo Mall',
            'content': 'shop nhiều đồ đẹp',
            'rating': 5,
            'createdAt': '2026-11-23T08:00:00Z',
            'reply': null,
          };
          final source = fixtures.FakeReviews()
            ..ownReviews = [review]
            ..detailReview = review;
          final capture = GlobalKey();
          await t.pumpWidget(
            MaterialApp(
              theme: AppTheme.light.copyWith(
                textTheme: AppTheme.light.textTheme.apply(fontFamily: 'Geist'),
              ),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(config.$2)),
                child: RepaintBoundary(key: capture, child: child!),
              ),
              home: detail
                  ? VisitorReviewDetailPage(reviewId: 'r1', source: source)
                  : VisitorMyReviewsPage(source: source),
            ),
          );
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
          expect(find.byKey(const ValueKey('review-poi-logo')), findsOneWidget);
          expect(find.byIcon(Icons.storefront_outlined), findsOneWidget);
          if (config.$2 == 1) {
            await t.runAsync(() async {
              final context = t.element(find.text('Uniqlo'));
              await precacheImage(
                const AssetImage(
                  'assets/backgrounds/entry/approved-sky-top.png',
                ),
                context,
              );
              await precacheImage(
                const AssetImage(
                  'assets/backgrounds/entry/approved-sky-bottom.png',
                ),
                context,
              );
            });
            await t.pumpAndSettle();
            final boundary =
                capture.currentContext!.findRenderObject()
                    as RenderRepaintBoundary;
            await t.runAsync(() async {
              final image = await boundary.toImage(pixelRatio: 2);
              final bytes = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              await File(
                'dist/review-${detail ? 'detail' : 'list'}-design.png',
              ).writeAsBytes(bytes!.buffer.asUint8List());
              image.dispose();
            });
          }
          if (detail) {
            await t.tap(find.byTooltip('Tùy chọn đánh giá'));
            await t.pumpAndSettle();
            expect(find.text('Sửa đánh giá'), findsOneWidget);
            expect(find.text('Xóa đánh giá'), findsOneWidget);
            expect(t.takeException(), isNull);
          }
        },
      );
    }
  }
  testWidgets(
    'building target uses its API logo and falls back on image failure',
    (t) async {
      final review = <String, dynamic>{
        ...fixtures.review,
        'target': 'BUILDING',
        'poiId': null,
        'poiName': null,
        'buildingLogoUrl': 'https://example.com/building.png',
        'poiLogoUrl': 'https://example.com/wrong.png',
        'reply': null,
      };
      final source = fixtures.FakeReviews()..detailReview = review;
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light.copyWith(
            textTheme: AppTheme.light.textTheme.apply(fontFamily: 'Geist'),
          ),
          home: VisitorReviewDetailPage(reviewId: 'r1', source: source),
        ),
      );
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('review-building-logo')),
        findsOneWidget,
      );
      expect(
        t.widget<WayFloNetworkImage>(find.byType(WayFloNetworkImage)).url,
        'https://example.com/building.png',
      );
      final image = t.widget<WayFloNetworkImage>(
        find.byType(WayFloNetworkImage),
      );
      final fallback =
          image.errorBuilder!(
                t.element(find.byType(WayFloNetworkImage)),
                Exception('missing image'),
                null,
              )
              as Icon;
      expect(fallback.icon, Icons.apartment_rounded);
      expect(t.takeException(), isNull);
    },
  );
}
