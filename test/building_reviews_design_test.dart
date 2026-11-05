import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/data/models/building_review.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_details_sheet.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_photo_gallery.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_reviews_section.dart';
import 'package:wayflo_mobile/core/widgets/dash_profile.dart';
import 'support/fake_favorites_source.dart';
import 'support/fake_recommendation_source.dart';

const building = BuildingModel(
  id: 'demo',
  name: 'Wayflo Demo Mall',
  address: 'Nguyễn Xiển, TP. Thủ Đức',
  latitude: 10,
  longitude: 106,
  openingTime: '09:00',
  closingTime: '22:00',
  description: 'Không gian mua sắm, ăn uống và giải trí cho cả gia đình.',
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  Future<void> show(
    WidgetTester tester, {
    BuildingModel data = building,
    BuildingReviewCollection reviews = BuildingReviewCollection.preview,
    double scale = 1,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: BuildingDetailsPage(
          building: data,
          reviews: reviews,
          favorites: FakeFavoritesSource(),
          recommendationSource: FakeRecommendationSource(),
          onStartDirections: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder scroll() => find
      .descendant(
        of: find.byKey(const ValueKey('building-details-scroll')),
        matching: find.byType(Scrollable),
      )
      .first;
  test('mock summary is derived from three reviews, not invented total', () {
    final reviews = BuildingReviewCollection.preview;
    expect(reviews.items.length, 3);
    expect(reviews.average, closeTo(4.6667, .001));
    expect(reviews.isMock, isTrue);
    expect(
      reviews.items.expand((r) => r.photos).every((p) => p.isMock && p.isAsset),
      isTrue,
    );
  });
  testWidgets('mock gallery swipes and opens the selected photo full screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SafeArea(
            child: BuildingPhotoGallery(photos: buildingPreviewPhotos),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<BuildingPhotoGallery>(find.byType(BuildingPhotoGallery))
          .photos
          .every((p) => p.isMock),
      isTrue,
    );
    expect(find.text('1/3'), findsOneWidget);
    await tester.drag(
      find.byKey(const ValueKey('building-photo-carousel')),
      const Offset(-320, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('2/3'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Xem ảnh tòa nhà 2'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsWidgets);
    expect(find.text('2 / 3'), findsOneWidget);
    await tester.tap(find.byTooltip('Đóng ảnh'));
    await tester.pumpAndSettle();
    expect(find.text('2/3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'BE photos remain preferred and failed photos show a safe fallback',
    (tester) async {
      const api = BuildingModel(
        id: 'api',
        name: 'Real Mall',
        address: 'Address',
        latitude: 10,
        longitude: 106,
        images: ['https://example.com/image.jpg'],
      );
      await show(tester, data: api);
      final gallery = tester.widget<BuildingPhotoGallery>(
        find.byType(BuildingPhotoGallery),
      );
      expect(gallery.photos.single.source, api.images.single);
      expect(gallery.photos.single.isMock, isFalse);
      expect(find.text('Ảnh minh họa'), findsNothing);
      expect(find.text('Không tải được ảnh'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  for (final size in [const Size(320, 740), const Size(393, 820)]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('reviews, photos and sticky actions work $size text=$scale', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await show(tester, scale: scale);
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('all-building-reviews')),
          120,
          scrollable: scroll(),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Nội dung minh họa · Chưa phải đánh giá thật'),
          findsOneWidget,
        );
        expect(find.text('Chỉ đường'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('all-building-reviews')));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Minh Lê'),
          160,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.byType(BuildingReviewTile), findsWidgets);
        expect(find.text('Minh Lê'), findsOneWidget);
        expect(tester.takeException(), isNull);
        expect(find.byTooltip('Quay lại chi tiết tòa nhà'), findsOneWidget);
        await tester.tap(find.byTooltip('Quay lại chi tiết tòa nhà'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.bySemanticsLabel('Xem ảnh 1 trong đánh giá của Minh Lê'),
          100,
          scrollable: scroll(),
        );
        await Scrollable.ensureVisible(
          tester.element(
            find.bySemanticsLabel('Xem ảnh 1 trong đánh giá của Minh Lê'),
          ),
          alignment: .4,
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.bySemanticsLabel('Xem ảnh 1 trong đánh giá của Minh Lê'),
        );
        await tester.pumpAndSettle();
        expect(find.text('Ảnh trong đánh giá'), findsOneWidget);
        expect(find.text('1 / 3'), findsOneWidget);
        await tester.tap(find.byTooltip('Đóng ảnh'));
        await tester.pumpAndSettle();
        expect(find.text('Chỉ đường'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
  testWidgets('building previews five reviews and opens the rest', (
    tester,
  ) async {
    await show(
      tester,
      reviews: BuildingReviewCollection(
        isMock: false,
        items: [
          for (var index = 1; index <= 6; index++)
            BuildingReview(
              id: 'review-$index',
              name: 'Khách $index',
              initials: 'K',
              dateLabel: 'Hôm nay',
              stars: 5,
              comment: 'Nội dung đánh giá $index',
            ),
        ],
      ),
    );
    final more = find.text('Xem thêm');
    await tester.scrollUntilVisible(more, 160, scrollable: scroll());
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(tester.element(more), alignment: .5);
    await tester.pumpAndSettle();
    expect(find.byType(BuildingReviewTile), findsNWidgets(5));
    expect(find.text('Khách 6'), findsNothing);
    await tester.tap(more);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Khách 6'),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Khách 6').hitTestable(), findsOneWidget);
  });

  testWidgets('a real review collection is not mixed with mock reviews', (
    tester,
  ) async {
    const real = BuildingReviewCollection(
      isMock: false,
      items: [
        BuildingReview(
          name: 'Khách thật',
          avatarUrl: 'https://example.com/reviewer-avatar.png',
          initials: 'KT',
          dateLabel: 'Hôm nay',
          stars: 4,
          comment: 'Review API fixture',
        ),
      ],
    );
    await show(tester, reviews: real);
    await tester.scrollUntilVisible(
      find.byType(BuildingReviewsSection),
      120,
      scrollable: scroll(),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Nội dung minh họa · Chưa phải đánh giá thật'),
      findsNothing,
    );
    expect(find.text('Khách thật'), findsOneWidget);
    expect(find.text('Xem thêm'), findsNothing);
    expect(
      tester
          .widget<DashProfileAvatar>(
            find
                .descendant(
                  of: find.byType(BuildingReviewTile),
                  matching: find.byType(DashProfileAvatar),
                )
                .first,
          )
          .url,
      'https://example.com/reviewer-avatar.png',
    );
    expect(find.text('Minh Lê'), findsNothing);
  });
}
