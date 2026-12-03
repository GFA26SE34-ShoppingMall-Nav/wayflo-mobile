import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_models.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_source.dart';
import 'package:wayflo_mobile/features/notifications/data/notification_source.dart';
import 'package:wayflo_mobile/features/profile/presentation/pages/visitor_password_change_page.dart';
import 'package:wayflo_mobile/features/reviews/presentation/visitor_review_pages.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_assistant_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_preview_settings_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/offer_detail_page.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_offer_source.dart';
import 'visitor_offer_api_test.dart' show offer, payload;
import 'visitor_reviews_flow_test.dart' show FakeReviews, review;
import 'support/fake_notification_source.dart';

class PagedNotifications extends FakeNotificationSource {
  final pages = <int>[];
  bool fail = true;
  @override
  Future<List<WayfloNotification>> inbox({
    String? type,
    bool unreadOnly = false,
    int page = 0,
    int size = 20,
  }) async {
    pages.add(page);
    if (page == 1 && fail) {
      fail = false;
      throw StateError('network');
    }
    return List.generate(
      page == 0 ? 20 : 1,
      (i) => WayfloNotification(
        id: 'n${page * 20 + i}',
        type: 'EVENT',
        title: 'Thông báo ${page * 20 + i}',
        body: 'Nội dung',
        createdAt: null,
        read: false,
      ),
    );
  }
}

class PagedReviews extends FakeReviews {
  final pages = <int>[];
  @override
  Future<List<Map<String, dynamic>>> mine({int page = 0, int size = 20}) async {
    pages.add(page);
    return List.generate(
      page == 0 ? 20 : 1,
      (i) => {
        ...review,
        'reviewId': 'r${page * 20 + i}',
        'poiName': 'Cửa hàng ${page * 20 + i}',
      },
    );
  }
}

class LocationAssistant extends AssistantSource {
  final contexts = <AssistantContext>[];
  final histories = <List<AssistantTurn>>[];
  @override
  Future<AssistantReply> chat(
    String message, {
    List<AssistantTurn> history = const [],
    String? conversationId,
    AssistantContext context = const AssistantContext(),
    AssistantReplyTo? replyTo,
    AssistantEvent? event,
  }) async {
    contexts.add(context);
    histories.add(history);
    return contexts.length == 1
        ? const AssistantReply(
            reply: 'Bạn muốn tìm gần vị trí hiện tại?',
            clarify: AssistantClarify(
              id: 'loc',
              kind: 'LOCATION',
              question: 'Vị trí',
              options: [
                AssistantClarifyOption(
                  label: 'Dùng vị trí',
                  value: 'location',
                  action: 'REQUEST_LOCATION',
                ),
              ],
            ),
          )
        : const AssistantReply(reply: 'Đã tìm theo vị trí.');
  }

  @override
  Future<List<AssistantConversationSummary>> conversations({
    int limit = 20,
  }) async => [];
  @override
  Future<AssistantConversation> conversation(String id) =>
      throw UnimplementedError();
}

Future<void> bottom(WidgetTester t, String label) async {
  await t.scrollUntilVisible(
    find.text(label),
    500,
    scrollable: find.byType(Scrollable).first,
    maxScrolls: 50,
  );
  await t.pumpAndSettle();
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });
  testWidgets(
    'inbox continuation retries the same page and keeps earlier notifications',
    (t) async {
      final source = PagedNotifications();
      await t.pumpWidget(
        MaterialApp(
          home: VisitorPreviewSettingsPage(
            notifications: true,
            notificationSource: source,
          ),
        ),
      );
      await t.pumpAndSettle();
      await bottom(t, 'Xem thêm');
      await t.tap(find.text('Xem thêm'));
      await t.pumpAndSettle();
      expect(source.pages, [0, 1]);
      expect(find.text('Chưa tải được thông báo tiếp theo.'), findsOneWidget);
      await t.ensureVisible(find.text('Thử lại'));
      await t.drag(find.byType(ListView).first, const Offset(0, -250));
      await t.pumpAndSettle();
      await t.tap(find.text('Thử lại'));
      await t.pumpAndSettle();
      expect(source.pages, [0, 1, 1]);
      await bottom(t, 'Thông báo 20');
      expect(find.text('Thông báo 20'), findsOneWidget);
    },
  );
  testWidgets(
    'my reviews requests page one instead of truncating at initial list',
    (t) async {
      final source = PagedReviews();
      await t.pumpWidget(
        MaterialApp(home: VisitorMyReviewsPage(source: source)),
      );
      await t.pumpAndSettle();
      await bottom(t, 'Xem thêm đánh giá');
      await t.tap(find.text('Xem thêm đánh giá'));
      await t.pumpAndSettle();
      expect(source.pages, [0, 1]);
      expect(find.text('Xem thêm đánh giá'), findsNothing);
    },
  );
  for (final type in ['PROMOTION', 'BUILDING_EVENT']) {
    testWidgets('notification $type opens exact content with building scope', (
      t,
    ) async {
      WayfloNotification? opened;
      final n = WayfloNotification(
        id: 'n',
        type: 'EVENT',
        title: 'Mở nội dung',
        body: '',
        createdAt: null,
        read: true,
        targetType: type,
        targetId: 'target',
        buildingId: 'building',
      );
      await t.pumpWidget(
        MaterialApp(
          home: VisitorPreviewSettingsPage(
            notifications: true,
            notificationSource: FakeNotificationSource(inbox: [n]),
            contentLoader: (item) async {
              opened = item;
              return const Scaffold(body: Text('Chi tiết đã mở'));
            },
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Mở nội dung'));
      await t.pumpAndSettle();
      expect(opened?.targetId, 'target');
      expect(opened?.buildingId, 'building');
      expect(find.text('Chi tiết đã mở'), findsOneWidget);
    });
  }
  testWidgets(
    'password mismatch sends no API request; successful change blocks duplicates and ends session',
    (t) async {
      var calls = 0, ended = 0, signedOut = 0;
      final pending = Completer<void>();
      await t.pumpWidget(
        MaterialApp(
          home: VisitorPasswordChangePage(
            changePassword:
                ({
                  required oldPassword,
                  required newPassword,
                  required confirmPassword,
                }) {
                  calls++;
                  expect(oldPassword, 'oldpassword');
                  return pending.future;
                },
            endSession: () async {
              ended++;
            },
            onSignedOut: () {
              signedOut++;
            },
          ),
        ),
      );
      final fields = find.byType(TextFormField);
      await t.enterText(fields.at(0), 'oldpassword');
      await t.enterText(fields.at(1), 'NewPassword1');
      await t.enterText(fields.at(2), 'wrong');
      await t.ensureVisible(find.widgetWithText(FilledButton, 'Đổi mật khẩu'));
      await t.tap(find.widgetWithText(FilledButton, 'Đổi mật khẩu'));
      await t.pumpAndSettle();
      expect(calls, 0);
      expect(find.text('Mật khẩu nhập lại không khớp.'), findsOneWidget);
      await t.enterText(fields.at(2), 'NewPassword1');
      await t.ensureVisible(find.widgetWithText(FilledButton, 'Đổi mật khẩu'));
      await t.tap(find.widgetWithText(FilledButton, 'Đổi mật khẩu'));
      await t.pump();
      expect(calls, 1);
      expect(
        t.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      pending.complete();
      await t.pumpAndSettle();
      expect(ended, 1);
      expect(find.text('Đã đổi mật khẩu'), findsOneWidget);
      await t.tap(find.widgetWithText(FilledButton, 'Đăng nhập'));
      await t.pumpAndSettle();
      expect(signedOut, 1);
    },
  );
  testWidgets(
    'assistant location requires consent, resumes once and is absent from history',
    (t) async {
      final source = LocationAssistant();
      var requested = 0;
      await t.pumpWidget(
        MaterialApp(
          home: VisitorAssistantPage(
            source: source,
            locationRequester: () async {
              requested++;
              return AssistantDeviceLocation(
                latitude: 10.8,
                longitude: 106.7,
                at: DateTime.now(),
                accuracyM: 15,
              );
            },
          ),
        ),
      );
      await t.enterText(find.byType(TextField), 'Gần tôi');
      await t.tap(find.byTooltip('Gửi tin nhắn'));
      await t.pumpAndSettle();
      expect(requested, 0);
      expect(source.contexts.first.location, isNull);
      await t.ensureVisible(find.text('Dùng vị trí'));
      await t.tap(find.text('Dùng vị trí'));
      await t.pumpAndSettle();
      expect(requested, 0);
      await t.tap(find.text('Cho phép vị trí'));
      await t.pumpAndSettle();
      expect(requested, 1);
      expect(source.contexts.length, 2);
      expect(source.contexts.last.location?.latitude, 10.8);
      expect(
        source.histories.last.map((e) => e.text).join(),
        isNot(contains('106.7')),
      );
      await t.enterText(find.byType(TextField), 'Cảm ơn');
      await t.tap(find.byTooltip('Gửi tin nhắn'));
      await t.pumpAndSettle();
      expect(source.contexts.last.location, isNull);
    },
  );
  testWidgets('denied location keeps conversation and offers area entry', (
    t,
  ) async {
    final source = LocationAssistant();
    await t.pumpWidget(
      MaterialApp(
        home: VisitorAssistantPage(
          source: source,
          locationRequester: () async => null,
        ),
      ),
    );
    await t.enterText(find.byType(TextField), 'Gần tôi');
    await t.tap(find.byTooltip('Gửi tin nhắn'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Dùng vị trí'));
    await t.tap(find.text('Dùng vị trí'));
    await t.pumpAndSettle();
    await t.tap(find.text('Cho phép vị trí'));
    await t.pumpAndSettle();
    expect(source.contexts.length, 1);
    expect(
      find.text('Chưa lấy được vị trí. Bạn có thể nhập khu vực.'),
      findsOneWidget,
    );
    expect(
      t.widget<TextField>(find.byType(TextField)).controller!.text,
      'Tìm trung tâm gần ',
    );
  });
  test('stale and invalid device coordinates are not usable', () {
    expect(
      AssistantDeviceLocation(
        latitude: 10,
        longitude: 106,
        at: DateTime.now().subtract(const Duration(minutes: 3)),
      ).usable,
      false,
    );
    expect(
      AssistantDeviceLocation(
        latitude: 91,
        longitude: 106,
        at: DateTime.now(),
      ).usable,
      false,
    );
  });
  test('promotion feed retains backend last-page metadata', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: {
                'success': true,
                'data': {
                  'content': [payload()],
                  'last': false,
                },
              },
            ),
          );
        },
      ),
    );
    final result = await ApiVisitorOfferSource(dio).feed(const [], page: 1);
    expect(result.hasMore, true);
    expect(result.offers.single.id, 'promo');
  });
  testWidgets('offer impression is recorded once per route, never on rebuild', (
    t,
  ) async {
    final dio = AppDependencies.dioClient.dio;
    var impressions = 0;
    final interceptor = InterceptorsWrapper(
      onRequest: (request, handler) {
        if (request.path.endsWith('/views')) {
          impressions++;
          expect(request.data, {
            'targetType': 'PROMOTION',
            'targetId': 'promo',
          });
        }
        handler.resolve(Response(requestOptions: request, statusCode: 204));
      },
    );
    dio.interceptors.add(interceptor);
    addTearDown(() => dio.interceptors.remove(interceptor));
    await t.pumpWidget(const MaterialApp(home: OfferDetailPage(offer: offer)));
    await t.pumpAndSettle();
    await t.pumpWidget(const MaterialApp(home: OfferDetailPage(offer: offer)));
    await t.pumpAndSettle();
    expect(impressions, 1);
  });
}
