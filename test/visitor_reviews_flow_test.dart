import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/data/models/building_review.dart';
import 'package:wayflo_mobile/features/notifications/data/notification_source.dart';
import 'package:wayflo_mobile/features/reviews/data/review_source.dart';
import 'package:wayflo_mobile/features/reviews/presentation/visitor_review_pages.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_preview_settings_page.dart';
import 'support/fake_notification_source.dart';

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
    'toEarlierVersion': false,
  },
};

class FakeReviews implements ReviewSource {
  ReviewWriteInput? submitted;
  String? updatedId;

  @override
  Future<Map<String, dynamic>> detail(String reviewId) async => review;
  @override
  Future<List<Map<String, dynamic>>> mine({
    int page = 0,
    int size = 20,
  }) async => [review];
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
  ) async => review;
  @override
  Future<Map<String, dynamic>> createPoi(
    String buildingId,
    String poiId,
    ReviewWriteInput input,
  ) async {
    submitted = input;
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
  Future<void> delete(String reviewId) async {}
  @override
  Future<void> report(
    String reviewId, {
    required String reason,
    String? note,
  }) async {}
}

void main() {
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
    expect(find.text('Đã có phản hồi'), findsOneWidget);
    await tester.tap(find.text('Cộng Cà Phê'));
    await tester.pumpAndSettle();
    expect(find.byType(VisitorReviewDetailPage), findsOneWidget);
    expect(find.text('Phản hồi từ cửa hàng'), findsOneWidget);
    expect(find.text('Cảm ơn bạn đã ghé cửa hàng.'), findsOneWidget);
  });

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
