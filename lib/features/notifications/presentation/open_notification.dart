import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/notifications/data/notification_source.dart';
import 'package:wayflo_mobile/features/reviews/presentation/visitor_review_pages.dart';
import 'package:wayflo_mobile/features/incidents/presentation/visitor_incident_pages.dart';
import 'package:wayflo_mobile/features/visitor/presentation/notification_content_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_preview_settings_page.dart';

final notificationReadChanges = ValueNotifier<int>(0);

Future<void> openPushNotification(
  BuildContext context,
  Map<String, dynamic> data,
) async {
  final notification = WayfloNotification.fromJson({...data, 'read': false});
  try {
    await AppDependencies.notifications.markRead(notification.id);
    notificationReadChanges.value++;
  } catch (_) {
    if (context.mounted) {
      AppTopNotification.showError(
        context,
        'Chưa đánh dấu được thông báo. Vui lòng thử lại trong hộp thư.',
      );
    }
  }
  if (!context.mounted) return;
  final id = notification.targetId;
  Widget page = const VisitorPreviewSettingsPage(notifications: true);
  if (id != null && id.isNotEmpty) {
    switch (notification.targetType) {
      case 'REVIEW':
        page = VisitorReviewDetailPage(reviewId: id, focusReply: true);
      case 'INCIDENT_REPORT':
        page = VisitorIncidentDetailPage(reportId: id);
      case 'PROMOTION':
      case 'BUILDING_EVENT':
        page = NotificationContentPage(notification: notification);
    }
  }
  await Navigator.of(
    context,
    rootNavigator: true,
  ).push<void>(MaterialPageRoute(builder: (_) => page));
}
