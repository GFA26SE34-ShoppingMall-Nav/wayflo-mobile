import 'package:wayflo_mobile/features/visitor/presentation/visitor_flow_ui.dart';
import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/incidents/data/incident_source.dart';
import 'package:wayflo_mobile/features/incidents/presentation/visitor_incident_pages.dart';
import 'package:wayflo_mobile/features/reviews/data/review_source.dart';
import 'package:wayflo_mobile/features/notifications/data/notification_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_preview_settings_page.dart';
import 'support/fake_notification_source.dart';

class Reports implements IncidentSource {
  Map<String, dynamic> report = {
    'incidentReportId': 'r1',
    'buildingName': 'Demo Mall',
    'category': 'SAFETY',
    'status': 'SUBMITTED',
    'description': 'Sàn trơn gần thang máy',
    'createdAt': '2026-10-27T02:00:00Z',
    'location': {'floorName': 'Tầng 1', 'poiName': 'Store A'},
    'photoUrls': <String>[],
  };
  final pages = <int>[];
  int detailCalls = 0, cancels = 0;
  bool failList = false, failDetail = false, failCancel = false, many = false;
  bool empty = false;
  Completer<void>? cancelWait;
  @override
  Future<List<Map<String, dynamic>>> mine({int page = 0, int size = 20}) async {
    pages.add(page);
    if (failList) throw const NetworkException();
    if (empty) return [];
    if (!many) return [Map.of(report)];
    return page == 0
        ? List.generate(
            20,
            (i) => {
              ...report,
              'incidentReportId': 'r$i',
              'buildingName': 'Mall $i',
            },
          )
        : [
            {
              ...report,
              'incidentReportId': 'last',
              'buildingName': 'Last Mall',
            },
          ];
  }

  @override
  Future<Map<String, dynamic>> detail(String id) async {
    detailCalls++;
    if (failDetail) throw const NetworkException();
    return Map.of(report);
  }

  @override
  Future<void> cancel(String id) async {
    cancels++;
    if (cancelWait != null) await cancelWait!.future;
    if (failCancel) throw const ServerException('Báo cáo đã được tiếp nhận.');
    report = {...report, 'status': 'CANCELLED'};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> showPage(WidgetTester t, Widget page, {double scale = 1}) async {
  await t.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => t.binding.setSurfaceSize(null));
  await t.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: page,
    ),
  );
  await t.pumpAndSettle();
}

Future<void> tapText(WidgetTester t, String label) async {
  final finder = find.text(label);
  await t.ensureVisible(finder);
  await t.tap(finder);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('late review history cannot replace the incident tab', (t) async {
    final dio = Dio();
    RequestOptions? pending;
    RequestInterceptorHandler? response;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          pending = request;
          response = handler;
        },
      ),
    );
    await showPage(
      t,
      VisitorIncidentListPage(
        source: Reports(),
        reviewSource: ApiReviewSource(dio),
      ),
    );
    await t.tap(find.text('Đánh giá'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(pending, isNotNull);
    await tapText(t, 'Sự cố');
    expect(
      t
          .widget<Semantics>(
            find
                .ancestor(
                  of: find.text('Sự cố'),
                  matching: find.byType(Semantics),
                )
                .first,
          )
          .properties
          .selected,
      isTrue,
    );
    response!.resolve(
      Response(
        requestOptions: pending!,
        data: {
          'success': true,
          'data': {
            'content': [
              {
                'reportId': 'late',
                'reason': 'SPAM',
                'status': 'PENDING',
                'note': 'Late review report',
              },
            ],
          },
        },
      ),
    );
    await t.pumpAndSettle();
    expect(find.textContaining('Demo Mall'), findsOneWidget);
    expect(find.text('Late review report'), findsNothing);
    expect(t.takeException(), isNull);
  });

  test('duplicate review report uses the backend conflict reason', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) => handler.reject(
          DioException.badResponse(
            statusCode: 409,
            requestOptions: request,
            response: Response(
              requestOptions: request,
              statusCode: 409,
              data: {
                'error': {
                  'code': 'BUSINESS_RULE_VIOLATION',
                  'details': {'code': 'REVIEW_REPORT_ALREADY_SENT'},
                },
              },
            ),
          ),
        ),
      ),
    );
    await expectLater(
      ApiReviewSource(dio).report('review-id', reason: 'SPAM'),
      throwsA(
        isA<ServerException>().having(
          (error) => error.message,
          'message',
          'Bạn đã báo cáo đánh giá này rồi.',
        ),
      ),
    );
  });

  testWidgets('review report history shows the status returned by the API', (
    t,
  ) async {
    final dio = Dio();
    final paths = <String>[];
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          paths.add(request.path);
          handler.resolve(
            Response(
              requestOptions: request,
              data: {
                'success': true,
                'data': {
                  'content': [
                    for (final status in ['PENDING', 'ACCEPTED', 'DISMISSED'])
                      {'reportId': status, 'status': status, 'reason': 'SPAM'},
                  ],
                },
              },
            ),
          );
        },
      ),
    );
    await showPage(
      t,
      VisitorIncidentListPage(
        source: Reports(),
        reviewSource: ApiReviewSource(dio),
      ),
    );
    await tapText(t, 'Đánh giá');
    expect(paths, ['/api/v1/accounts/me/review-reports']);
    expect(find.text('Chờ xử lý'), findsOneWidget);
    expect(find.text('Đã gỡ đánh giá'), findsOneWidget);
    expect(find.text('Đã giữ lại đánh giá'), findsOneWidget);
    expect(find.text('Demo Mall'), findsNothing);
  });

  testWidgets('empty history gives guidance instead of a blank page', (
    t,
  ) async {
    await showPage(t, VisitorIncidentListPage(source: Reports()..empty = true));
    expect(find.textContaining('Bạn chưa gửi báo cáo nào.'), findsOneWidget);
    expect(find.text('Xem thêm báo cáo'), findsNothing);
  });

  testWidgets('cancel cannot be submitted twice while request is pending', (
    t,
  ) async {
    final source = Reports()..cancelWait = Completer<void>();
    await showPage(
      t,
      VisitorIncidentDetailPage(reportId: 'r1', source: source),
    );
    await tapText(t, 'Hủy báo cáo');
    await t.tap(find.text('Xác nhận hủy'));
    await t.pumpAndSettle();
    expect(source.cancels, 1);
    final button = t.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, 'Đang hủy…'),
    );
    expect(button.onPressed, isNull);
    source.cancelWait!.complete();
    await t.pumpAndSettle();
    expect(find.text('Đã hủy'), findsOneWidget);
  });

  testWidgets('visitor inbox opens own detail and header returns to inbox', (
    t,
  ) async {
    final previous = AppDependencies.incidents;
    final reports = Reports();
    AppDependencies.incidents = reports;
    addTearDown(() => AppDependencies.incidents = previous);
    final notifications = FakeNotificationSource(
      inbox: [
        const WayfloNotification(
          id: 'n1',
          type: 'INCIDENT',
          title: 'Báo cáo đã cập nhật',
          body: 'Xem báo cáo',
          createdAt: null,
          read: true,
          targetType: 'INCIDENT_REPORT',
          targetId: 'r1',
          buildingId: 'b1',
        ),
      ],
    );
    await showPage(
      t,
      VisitorPreviewSettingsPage(
        notifications: true,
        notificationSource: notifications,
      ),
    );
    await t.scrollUntilVisible(find.text('Báo cáo đã cập nhật'), 300);
    await tapText(t, 'Báo cáo đã cập nhật');
    expect(reports.detailCalls, 1);
    expect(find.byType(VisitorIncidentDetailPage), findsOneWidget);
    await t.tap(find.byTooltip('Quay lại'));
    await t.pumpAndSettle();
    expect(find.byType(VisitorIncidentDetailPage), findsNothing);
  });

  testWidgets(
    'list opens own detail and updates after cancellation and system back',
    (t) async {
      final source = Reports();
      await showPage(t, VisitorIncidentListPage(source: source));
      expect(
        find.descendant(
          of: find.byType(VisitorStatusBadge),
          matching: find.text('Chờ tiếp nhận'),
        ),
        findsOneWidget,
      );
      await tapText(t, 'An toàn');
      expect(find.text('Sàn trơn gần thang máy'), findsOneWidget);
      expect(find.text('Tầng 1 · Store A'), findsOneWidget);
      await tapText(t, 'Hủy báo cáo');
      expect(source.cancels, 0);
      await tapText(t, 'Xác nhận hủy');
      expect(source.cancels, 1);
      expect(find.text('Đã hủy'), findsOneWidget);
      expect(find.text('Hủy báo cáo'), findsNothing);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(VisitorStatusBadge),
          matching: find.text('Đã hủy'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'list retries and continues pagination without replacing old rows',
    (t) async {
      final source = Reports()..failList = true;
      await showPage(t, VisitorIncidentListPage(source: source));
      expect(find.textContaining('Không thể kết nối mạng'), findsOneWidget);
      source
        ..failList = false
        ..many = true;
      await tapText(t, 'Thử lại');
      await t.scrollUntilVisible(
        find.text('Xem thêm báo cáo'),
        500,
        scrollable: find.byType(Scrollable).first,
      );
      await tapText(t, 'Xem thêm báo cáo');
      expect(source.pages, [0, 0, 1]);
      expect(find.textContaining('Last Mall'), findsOneWidget);
      expect(find.text('Xem thêm báo cáo'), findsNothing);
    },
  );

  for (final status in ['IN_PROGRESS', 'RESOLVED', 'REJECTED', 'CANCELLED']) {
    testWidgets(
      '$status report has no cancel action and displays building reply',
      (t) async {
        final source = Reports();
        source.report = {
          ...source.report,
          'status': status,
          'resolutionNote': 'Đã kiểm tra và xử lý.',
        };
        await showPage(
          t,
          VisitorIncidentDetailPage(reportId: 'r1', source: source),
        );
        expect(find.text('Hủy báo cáo'), findsNothing);
        expect(find.text('Đã kiểm tra và xử lý.'), findsOneWidget);
        expect(source.cancels, 0);
      },
    );
  }

  testWidgets('cancel dialog can be dismissed without sending request', (
    t,
  ) async {
    final source = Reports();
    await showPage(
      t,
      VisitorIncidentDetailPage(reportId: 'r1', source: source),
    );
    await tapText(t, 'Hủy báo cáo');
    await tapText(t, 'Giữ báo cáo');
    expect(source.cancels, 0);
  });

  testWidgets('cancel conflict preserves report and shows server error', (
    t,
  ) async {
    final source = Reports()..failCancel = true;
    await showPage(
      t,
      VisitorIncidentDetailPage(reportId: 'r1', source: source),
    );
    await tapText(t, 'Hủy báo cáo');
    await tapText(t, 'Xác nhận hủy');
    expect(find.text('Báo cáo đã được tiếp nhận.'), findsOneWidget);
    expect(find.text('Chờ tiếp nhận'), findsOneWidget);
  });

  testWidgets('successful cancel stays cancelled when refresh fails', (
    t,
  ) async {
    final source = Reports();
    await showPage(
      t,
      VisitorIncidentDetailPage(reportId: 'r1', source: source),
    );
    source.failDetail = true;
    await tapText(t, 'Hủy báo cáo');
    await tapText(t, 'Xác nhận hủy');
    expect(find.text('Đã hủy'), findsOneWidget);
    expect(find.text('Hủy báo cáo'), findsNothing);
    expect(source.cancels, 1);
  });

  testWidgets('detail retry recovers and layout supports large text', (
    t,
  ) async {
    final source = Reports()..failDetail = true;
    await showPage(
      t,
      VisitorIncidentDetailPage(reportId: 'r1', source: source),
      scale: 1.5,
    );
    source.failDetail = false;
    await tapText(t, 'Thử lại');
    expect(find.text('Chi tiết báo cáo'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'shared inbox delegates staff incident navigation with building scope',
    (t) async {
      (String, String?)? selected;
      final notifications = FakeNotificationSource(
        inbox: [
          const WayfloNotification(
            id: 'n1',
            type: 'INCIDENT',
            title: 'Có sự cố mới',
            body: 'Xem sự cố',
            createdAt: null,
            read: false,
            targetType: 'INCIDENT_REPORT',
            targetId: 'r1',
            buildingId: 'b1',
          ),
        ],
      );
      await showPage(
        t,
        VisitorPreviewSettingsPage(
          notifications: true,
          notificationSource: notifications,
          onIncidentSelected: (id, building) async {
            selected = (id, building);
          },
        ),
      );
      await t.scrollUntilVisible(find.text('Có sự cố mới'), 300);
      await tapText(t, 'Có sự cố mới');
      expect(selected, ('r1', 'b1'));
      expect(find.byType(VisitorIncidentDetailPage), findsNothing);
    },
  );
}
