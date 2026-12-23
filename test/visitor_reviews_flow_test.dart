import 'package:flutter/material.dart';
import 'building_events_section_test.dart' show Events;
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/data/models/building_review.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_reviews_section.dart';
import 'package:wayflo_mobile/features/notifications/data/notification_source.dart';
import 'package:wayflo_mobile/features/reviews/data/review_source.dart';
import 'package:wayflo_mobile/features/reviews/presentation/visitor_review_pages.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_preview_settings_page.dart';
import 'support/fake_notification_source.dart';
import 'support/fake_favorites_source.dart';
import 'support/fake_recommendation_source.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_details_sheet.dart';

const review = <String, dynamic>{
  'reviewId': 'r1',
  'target': 'POI',
  'buildingId': 'b1',
  'buildingName': 'WayFlo Demo Mall',
  'poiId': 'p1',
  'poiName': 'Cộng Cà Phê',
  'rating': 4,
  'content': 'Không gian đẹp, phục vụ nhanh.',
  'visited': true,
  'mine': true,
  'status': 'VISIBLE',
  'createdAt': '2026-10-20T08:00:00Z',
  'author': {'displayName': 'Gia Gia', 'avatarUrl': null},
  'photos': [],
  'reply': {
    'content': 'Cảm ơn bạn đã ghé cửa hàng.',
    'by': 'STORE',
    'repliedAt': '2026-10-21T08:00:00Z',
    'toEarlierVersion': false,
  },
};

class FakeReviews implements ReviewSource {
  ReviewWriteInput? submitted;
  String? updatedId;
  String? deletedId;
  String? createdTarget;
  Map<String, dynamic>? ownBuildingReview;
  Map<String, dynamic> detailReview = review;
  bool failSummary = false;
  String? hiddenReason;
  List<Map<String, dynamic>> ownReviews = [review];

  @override
  Future<List<Map<String, dynamic>>> myReports({
    int page = 0,
    int size = 20,
  }) async => [];

  @override
  Future<Map<String, dynamic>> buildingSummary(String buildingId) async {
    if (failSummary) throw Exception('offline');
    return {
      'ratingAvg': 4.5,
      'ratingCount': 2,
      'myReview': ownBuildingReview,
      'myReviewHiddenReason': hiddenReason,
    };
  }

  @override
  Future<Map<String, dynamic>> detail(String reviewId) async => detailReview;
  @override
  Future<List<Map<String, dynamic>>> mine({
    int page = 0,
    int size = 20,
  }) async => ownReviews;
  @override
  Future<BuildingReviewCollection> buildingReviews(
    String buildingId, {
    int page = 0,
    int size = 20,
  }) async => const BuildingReviewCollection(items: [], isMock: false);
  @override
  Future<BuildingReviewCollection> poiReviews(
    String buildingId,
    String poiId, {
    int page = 0,
    int size = 20,
  }) async => const BuildingReviewCollection(items: [], isMock: false);
  @override
  Future<Map<String, dynamic>> poiSummary(
    String buildingId,
    String poiId,
  ) async => const {'ratingAvg': 4.5, 'ratingCount': 2, 'myReview': null};
  @override
  Future<Map<String, dynamic>> createBuilding(
    String buildingId,
    ReviewWriteInput input,
  ) async {
    submitted = input;
    createdTarget = 'BUILDING';
    return review;
  }

  @override
  Future<Map<String, dynamic>> createPoi(
    String buildingId,
    String poiId,
    ReviewWriteInput input,
  ) async {
    submitted = input;
    createdTarget = 'POI';
    return review;
  }

  @override
  Future<Map<String, dynamic>> update(
    String reviewId,
    ReviewWriteInput input,
  ) async {
    updatedId = reviewId;
    submitted = input;
    return review;
  }

  @override
  Future<void> delete(String reviewId) async => deletedId = reviewId;
  @override
  Future<void> report(
    String reviewId, {
    required String reason,
    String? note,
  }) async {}
}

class BuildingFlowReviews extends FakeReviews {
  int loads = 0;
  @override
  Future<BuildingReviewCollection> buildingReviews(
    String buildingId, {
    int page = 0,
    int size = 20,
  }) async {
    loads++;
    final mine = submitted == null
        ? null
        : BuildingReview(
            id: 'own-building',
            name: 'Lan',
            initials: 'L',
            dateLabel: 'Hôm nay',
            stars: submitted!.rating,
            comment: submitted!.content ?? '',
          );
    return BuildingReviewCollection(
      items: [?mine],
      isMock: false,
      totalCount: mine == null ? 0 : 1,
      ratingAverage: mine?.stars.toDouble() ?? 0,
      myReview: mine,
    );
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets(
    'building details opens writer and refreshes review and edit action after submit',
    (t) async {
      final source = BuildingFlowReviews();
      await t.pumpWidget(
        MaterialApp(
          home: BuildingDetailsPage(
            building: const BuildingModel(
              id: 'b1',
              name: 'Mall',
              address: 'Address',
              latitude: 10,
              longitude: 106,
            ),
            favorites: FakeFavoritesSource(),
            recommendationSource: FakeRecommendationSource(),
            reviewSource: source,
            eventSource: Events(),
          ),
        ),
      );
      await t.pumpAndSettle();
      final scroll = find
          .descendant(
            of: find.byKey(const ValueKey('building-details-scroll')),
            matching: find.byType(Scrollable),
          )
          .first;
      await t.scrollUntilVisible(
        find.byKey(const ValueKey('write-building-review')),
        200,
        scrollable: scroll,
      );
      await t.ensureVisible(find.byTooltip('4 sao').last);
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('4 sao').last);
      await t.pumpAndSettle();
      expect(find.byType(VisitorReviewComposerPage), findsOneWidget);
      expect(find.text('Đánh giá tòa nhà'), findsOneWidget);
      await t.enterText(find.byType(TextField), 'Dịch vụ tòa nhà tốt');
      await t.tap(find.text('Gửi đánh giá'));
      await t.pumpAndSettle();
      expect(source.createdTarget, 'BUILDING');
      expect(source.loads, 2);
      expect(find.text('Sửa đánh giá của bạn'), findsOneWidget);
      expect(find.text('Dịch vụ tòa nhà tốt'), findsOneWidget);
      expect(find.textContaining('Trải nghiệm tại'), findsNothing);
      expect(find.text('Xem 3D'), findsOneWidget);
      expect(find.text('Chỉ đường'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'hidden review opens a compact popup without entering the composer',
    (t) async {
      final source = FakeReviews()..hiddenReason = 'Nội dung vi phạm quy định.';
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => openVisitorReviewComposer(
                  context,
                  buildingId: 'b1',
                  placeName: 'WayFlo Demo Mall',
                  initialRating: 4,
                  source: source,
                ),
                child: const Text('Đánh giá'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Đánh giá'));
      await t.pumpAndSettle();
      expect(find.text('Chưa thể đánh giá'), findsOneWidget);
      expect(find.text('Lý do: Nội dung vi phạm quy định.'), findsOneWidget);
      expect(find.byType(VisitorReviewComposerPage), findsNothing);
      expect(source.submitted, isNull);
      await t.tap(find.text('Đã hiểu'));
      await t.pumpAndSettle();
      expect(find.text('Đánh giá'), findsOneWidget);
      expect(find.text('Chưa thể đánh giá'), findsNothing);
    },
  );

  testWidgets('building composer posts a building review, not a POI review', (
    t,
  ) async {
    final source = FakeReviews();
    await t.pumpWidget(
      MaterialApp(
        home: VisitorReviewComposerPage(
          buildingId: 'b1',
          placeName: 'WayFlo Demo Mall',
          initialRating: 4,
          source: source,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Sảnh sạch và dễ tìm đường');
    await t.tap(find.text('Gửi đánh giá'));
    await t.pumpAndSettle();
    expect(source.createdTarget, 'BUILDING');
    expect(source.submitted?.rating, 4);
  });

  testWidgets(
    'existing building review is edited and existing photos retained',
    (t) async {
      final source = FakeReviews()
        ..ownBuildingReview = {
          ...review,
          'poiId': null,
          'rating': 3,
          'photos': [
            {'photoId': 'photo-1', 'url': 'https://example.test/p.jpg'},
          ],
        };
      await t.pumpWidget(
        MaterialApp(
          home: VisitorReviewComposerPage(
            buildingId: 'b1',
            placeName: 'WayFlo Demo Mall',
            initialRating: 5,
            source: source,
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Không gian đẹp, phục vụ nhanh.'), findsOneWidget);
      await t.scrollUntilVisible(
        find.text('Cập nhật đánh giá'),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await t.tap(find.text('Cập nhật đánh giá'));
      await t.pumpAndSettle();
      expect(source.updatedId, 'r1');
      expect(source.createdTarget, isNull);
      expect(source.submitted?.keepPhotoIds, ['photo-1']);
      expect(source.submitted?.rating, 3);
    },
  );

  testWidgets(
    'failed own-review lookup blocks duplicate posting and can retry',
    (t) async {
      final source = FakeReviews()..failSummary = true;
      await t.pumpWidget(
        MaterialApp(
          home: VisitorReviewComposerPage(
            buildingId: 'b1',
            placeName: 'Mall',
            initialRating: 5,
            source: source,
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.text('Gửi đánh giá'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        t
            .widget<FilledButton>(
              find.byWidgetPredicate((w) => w is FilledButton),
            )
            .onPressed,
        isNull,
      );
      source.failSummary = false;
      await t.tap(find.text('Thử lại'));
      await t.pumpAndSettle();
      expect(
        t
            .widget<FilledButton>(
              find.byWidgetPredicate((w) => w is FilledButton),
            )
            .onPressed,
        isNotNull,
      );
    },
  );

  testWidgets(
    'customer-review heading and preview remain with a write component',
    (t) async {
      var writes = 0;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BuildingReviewsSection(
              buildingName: 'Mall',
              reviews: const BuildingReviewCollection(
                isMock: false,
                items: [
                  BuildingReview(
                    name: 'Lan',
                    initials: 'L',
                    dateLabel: 'Hôm nay',
                    stars: 4,
                    comment: 'Sạch sẽ',
                  ),
                ],
              ),
              onWriteReview: () => writes++,
            ),
          ),
        ),
      );
      expect(find.text('Đánh giá khách hàng'), findsOneWidget);
      expect(find.text('Xem tất cả'), findsOneWidget);
      expect(find.text('Sạch sẽ'), findsOneWidget);
      await t.tap(find.text('Viết đánh giá'));
      expect(writes, 1);
    },
  );
  testWidgets('arrival review composer submits selected stars and comment', (
    tester,
  ) async {
    final source = FakeReviews();
    await tester.pumpWidget(
      MaterialApp(
        home: VisitorReviewComposerPage(
          buildingId: 'b1',
          poiId: 'p1',
          placeName: 'Watsons',
          initialRating: 4,
          source: source,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Dịch vụ tốt');
    expect(find.text('Trải nghiệm của bạn thế nào?'), findsOneWidget);
    expect(find.text('Đánh giá địa điểm'), findsOneWidget);
    await tester.tap(find.text('Gửi đánh giá'));
    await tester.pumpAndSettle();
    expect(source.submitted?.rating, 4);
    expect(source.submitted?.content, 'Dịch vụ tốt');
    expect(find.byType(VisitorReviewComposerPage), findsNothing);
  });

  testWidgets('Visitor can open own review and see store reply', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: VisitorMyReviewsPage(source: FakeReviews())),
    );
    await tester.pumpAndSettle();
    expect(find.text('Cộng Cà Phê'), findsOneWidget);
    expect(find.text('1 đánh giá'), findsOneWidget);
    expect(find.text('Địa điểm'), findsOneWidget);
    await tester.tap(find.text('Cộng Cà Phê'));
    await tester.pumpAndSettle();
    expect(find.byType(VisitorReviewDetailPage), findsOneWidget);
    expect(find.text('Phản hồi'), findsOneWidget);
    expect(find.text('Cửa hàng'), findsOneWidget);
    expect(find.text('21/10/2026'), findsOneWidget);
    expect(find.text('Cảm ơn bạn đã ghé cửa hàng.'), findsOneWidget);
    await tester.tap(find.byTooltip('Tùy chọn đánh giá'));
    await tester.pumpAndSettle();
    expect(find.text('Sửa đánh giá'), findsOneWidget);
    expect(find.text('Xóa đánh giá'), findsOneWidget);
  });

  testWidgets('Hidden review list opens full reason only on detail', (
    tester,
  ) async {
    final reason = List.filled(
      30,
      'Lý do dài do ban quản lý cung cấp.',
    ).join(' ');
    final hidden = {...review, 'status': 'HIDDEN', 'hiddenReason': reason};
    final source = FakeReviews()
      ..ownReviews = [hidden]
      ..detailReview = hidden;
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.5)),
          child: child!,
        ),
        home: VisitorMyReviewsPage(source: source),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('my-review-building-filter')),
      findsNothing,
    );
    expect(find.text('Đã bị gỡ'), findsOneWidget);
    expect(find.text('Đã phản hồi'), findsOneWidget);
    expect(find.text(reason), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Cộng Cà Phê'));
    await tester.pumpAndSettle();
    expect(find.byType(VisitorReviewDetailPage), findsOneWidget);
    expect(find.byTooltip('Tùy chọn đánh giá'), findsNothing);
    await tester.scrollUntilVisible(
      find.text(reason),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(reason), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Cảm ơn bạn đã ghé cửa hàng.'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Cảm ơn bạn đã ghé cửa hàng.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Own reviews filter by building ID', (tester) async {
    final source = FakeReviews()
      ..ownReviews = [
        review,
        const {
          'reviewId': 'r2',
          'target': 'BUILDING',
          'buildingId': 'b2',
          'buildingName': 'Tòa nhà khác',
          'rating': 5,
        },
      ];
    await tester.pumpWidget(
      MaterialApp(home: VisitorMyReviewsPage(source: source)),
    );
    await tester.pumpAndSettle();
    expect(find.text('2 đánh giá'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('my-review-building-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tòa nhà khác').last);
    await tester.pumpAndSettle();
    expect(find.text('1 đánh giá'), findsOneWidget);
    expect(find.text('Cộng Cà Phê'), findsNothing);
    expect(find.text('Đánh giá tòa nhà'), findsOneWidget);
  });

  testWidgets('own POI review exposes compact edit and delete menu', (
    tester,
  ) async {
    var edited = false;
    var deleted = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BuildingReviewsSection(
            buildingName: 'Cộng Cà Phê',
            reviews: const BuildingReviewCollection(
              isMock: false,
              items: [
                BuildingReview(
                  id: 'r1',
                  name: 'Gia Gia',
                  initials: 'GG',
                  dateLabel: 'Hôm nay',
                  stars: 5,
                  comment: 'Không gian đẹp.',
                ),
              ],
            ),
            myReviewId: 'r1',
            onEditMyReview: () => edited = true,
            onDeleteMyReview: () => deleted = true,
          ),
        ),
      ),
    );
    expect(find.text('Đánh giá của bạn'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('my-review-menu')));
    await tester.pumpAndSettle();
    expect(find.text('Sửa đánh giá'), findsOneWidget);
    expect(find.text('Xóa đánh giá'), findsOneWidget);
    await tester.tap(find.text('Sửa đánh giá'));
    await tester.pumpAndSettle();
    expect(edited, isTrue);
    expect(deleted, isFalse);
  });

  testWidgets('own review deletion asks for confirmation and calls API', (
    tester,
  ) async {
    final source = FakeReviews();
    await tester.pumpWidget(
      MaterialApp(
        home: VisitorReviewDetailPage(
          reviewId: 'r1',
          source: source,
          initialReview: review,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tùy chọn đánh giá'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xóa đánh giá'));
    await tester.pumpAndSettle();
    expect(find.text('Xóa đánh giá?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Xóa đánh giá'));
    await tester.pumpAndSettle();
    expect(source.deletedId, 'r1');
  });

  for (final ownReview in [false, true]) {
    testWidgets(
      'review photos open fullscreen and close on pull (own=$ownReview)',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(390, 844);
        tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
        addTearDown(tester.view.reset);
        const photos = [
          BuildingPhoto('assets/images/sky_glass/facade.png'),
          BuildingPhoto('assets/images/sky_glass/coffee.png'),
        ];
        final reviewWithPhotos = <String, dynamic>{
          ...review,
          'photos': [
            for (final photo in photos) {'url': photo.source},
          ],
        };
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(platform: TargetPlatform.iOS),
            home: ownReview
                ? VisitorReviewDetailPage(
                    reviewId: 'r1',
                    source: FakeReviews()..detailReview = reviewWithPhotos,
                    initialReview: reviewWithPhotos,
                  )
                : const Scaffold(
                    body: SafeArea(
                      child: BuildingReviewTile(
                        review: BuildingReview(
                          name: 'Gia Gia',
                          initials: 'GG',
                          dateLabel: 'Hôm nay',
                          stars: 4,
                          comment: 'Không gian đẹp.',
                          photos: photos,
                        ),
                      ),
                    ),
                  ),
          ),
        );
        await tester.pumpAndSettle();
        final second = find.bySemanticsLabel(
          ownReview
              ? 'Xem ảnh 2 trong đánh giá'
              : 'Xem ảnh 2 trong đánh giá của Gia Gia',
        );
        await tester.ensureVisible(second);
        await tester.tap(second);
        await tester.pumpAndSettle();
        expect(find.byType(InteractiveViewer), findsOneWidget);
        expect(find.text('2 / 2'), findsOneWidget);
        await tester.drag(find.byType(PageView), const Offset(320, 0));
        await tester.pumpAndSettle();
        expect(find.text('1 / 2'), findsOneWidget);
        await tester.timedDrag(
          find.byType(InteractiveViewer),
          const Offset(0, 200),
          const Duration(milliseconds: 400),
        );
        await tester.pumpAndSettle();
        expect(second.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('review notification exposes navigation affordance', (
    tester,
  ) async {
    final notifications = FakeNotificationSource(
      inbox: const [
        WayfloNotification(
          id: 'n1',
          type: 'REVIEW',
          title: 'Đánh giá của bạn đã được phản hồi',
          body: 'Cộng Cà Phê đã phản hồi đánh giá của bạn.',
          createdAt: null,
          read: false,
          targetType: 'REVIEW',
          targetId: 'r1',
          buildingId: 'b1',
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: VisitorPreviewSettingsPage(
          notifications: true,
          notificationSource: notifications,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Đánh giá của bạn đã được phản hồi'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
  });
}
