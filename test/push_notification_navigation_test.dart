import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/features/notifications/presentation/open_notification.dart';
import 'package:wayflo_mobile/features/reviews/presentation/visitor_review_pages.dart';
import 'support/fake_notification_source.dart';
import 'visitor_reviews_flow_test.dart' show FakeReviews, review;

class ReadTrackingSource extends FakeNotificationSource {
  final reads = <String>[];
  @override
  Future<void> markRead(String id) async => reads.add(id);
}

void main() {
  testWidgets(
    'push opens exact review, marks read and focuses a reply after long content',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(390, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final previousNotifications = AppDependencies.notifications;
      final previousReviews = AppDependencies.reviews;
      addTearDown(() {
        AppDependencies.notifications = previousNotifications;
        AppDependencies.reviews = previousReviews;
      });
      final notifications = ReadTrackingSource();
      AppDependencies.notifications = notifications;
      AppDependencies.reviews = FakeReviews()
        ..detailReview = {
          ...review,
          'content': List.filled(40, 'Long review content').join('\n'),
        };
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => openPushNotification(context, {
                  'notificationId': 'notification-1',
                  'type': 'REVIEW',
                  'targetType': 'REVIEW',
                  'targetId': 'r1',
                  'buildingId': 'b1',
                }),
                child: const Text('Open push'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open push'));
      await tester.pumpAndSettle();
      expect(notifications.reads, ['notification-1']);
      final page = tester.widget<VisitorReviewDetailPage>(
        find.byType(VisitorReviewDetailPage),
      );
      expect(page.reviewId, 'r1');
      expect(page.focusReply, isTrue);
      expect(find.text('Phản hồi').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
