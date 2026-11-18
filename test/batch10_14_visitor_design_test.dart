import 'package:wayflo_mobile/features/notifications/data/notification_source.dart';
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_models.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_source.dart';
import 'package:wayflo_mobile/features/assistant/presentation/assistant_history_page.dart';
import 'package:wayflo_mobile/features/assistant/presentation/assistant_cards.dart';
import 'package:wayflo_mobile/features/building/data/models/building_review.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_reviews_section.dart';
import 'package:wayflo_mobile/features/incidents/presentation/visitor_incident_pages.dart';
import 'package:wayflo_mobile/features/reviews/presentation/review_report_sheet.dart';
import 'package:wayflo_mobile/features/reviews/presentation/visitor_review_pages.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';
import 'package:wayflo_mobile/features/incidents/presentation/incident_report_page.dart';
import 'package:wayflo_mobile/features/incidents/data/incident_location.dart';
import 'package:wayflo_mobile/features/visitor/presentation/saved_places_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_assistant_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_preview_settings_page.dart';
import 'support/fake_favorites_source.dart';
import 'support/fake_notification_source.dart';
import 'visitor_reviews_flow_test.dart' show FakeReviews;
import 'visitor_incident_pages_test.dart' show Reports;

class _History implements AssistantSource {
  @override
  Future<List<AssistantConversationSummary>> conversations({
    int limit = 20,
  }) async => [
    AssistantConversationSummary(
      conversationId: 'chat',
      title: 'Tìm quán cà phê',
      preview: 'Một địa điểm phù hợp để nghỉ chân.',
      updatedAt: DateTime(2026, 10, 30, 9),
    ),
  ];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ReviewReports extends FakeReviews {
  int calls = 0;
  String? id, reason, note;
  bool fail = false;
  Completer<void>? wait;
  @override
  Future<void> report(
    String reviewId, {
    required String reason,
    String? note,
  }) async {
    calls++;
    id = reviewId;
    this.reason = reason;
    this.note = note;
    if (wait != null) await wait!.future;
    if (fail) throw StateError('offline');
  }
}

class _OfflineNotifications extends FakeNotificationSource {
  bool fail = true;
  @override
  Future<List<WayfloNotification>> inbox({
    String? type,
    bool unreadOnly = false,
    int page = 0,
    int size = 20,
  }) async {
    if (fail) throw StateError('offline');
    return [];
  }
}

const _poi = SearchItem(
  type: SearchResultType.poi,
  id: 'cafe',
  name: 'Highlands Coffee',
  buildingName: 'Vincom Grand Park',
  floorName: 'Tầng G',
);

void main() {
  setUpAll(() async {
    final fonts = FontLoader('Geist');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      fonts.addFont(rootBundle.load('assets/fonts/Geist-$weight.ttf'));
    }
    await fonts.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  Future<void> show(WidgetTester t, Widget page, {double scale = 1}) async {
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: RepaintBoundary(key: const ValueKey('batch10-14'), child: page),
      ),
    );
    await t.pumpAndSettle();
  }

  final pages = <String, Widget Function()>{
    'assistant-cards': () => Scaffold(
      body: SingleChildScrollView(
        child: AssistantCardShelf(
          onTap: (_) {},
          cards: [
            const AssistantPoiCard(
              poiId: 'coffee',
              title: 'Highlands Coffee',
              buildingName: 'Vincom Grand Park',
              floorName: 'Tầng G',
              category: 'Cà phê',
              openNow: true,
              hoursToday: '09:00–22:00',
            ),
            AssistantEventCard(
              eventId: 'music',
              title: 'Đêm nhạc cuối tuần',
              buildingName: 'Vincom Grand Park',
              eventType: 'ENTERTAINMENT',
              live: true,
              startTime: DateTime(2026, 10, 30, 18),
              endTime: DateTime(2026, 10, 30, 21),
            ),
          ],
        ),
      ),
    ),
    'assistant': () =>
        VisitorAssistantPage(sender: (_) async => 'Mình có thể giúp gì?'),
    'history': () => AssistantHistoryPage(
      source: _History(),
      now: () => DateTime(2026, 10, 30),
    ),
    'saved': () => SavedPlacesPage(
      onBuilding: (_) {},
      onExplore: () {},
      favorites: FakeFavoritesSource(pois: [_poi]),
    ),
    'map-settings': () => const VisitorPreviewSettingsPage(),
    'notifications': () => VisitorPreviewSettingsPage(
      notifications: true,
      notificationSource: FakeNotificationSource(),
    ),
    'review': () => VisitorReviewComposerPage(
      buildingId: 'mall',
      placeName: 'Vincom Grand Park',
      initialRating: 4,
      source: FakeReviews(),
    ),
    'own-reviews': () => VisitorMyReviewsPage(source: FakeReviews()),
    'own-review-detail': () =>
        VisitorReviewDetailPage(reviewId: 'r1', source: FakeReviews()),
    'report-review': () => Scaffold(
      body: ReviewReportSheet(
        reviewId: 'other-review',
        source: _ReviewReports(),
      ),
    ),
    'incident-form': () => IncidentReportPage(
      buildingId: 'mall',
      buildingName: 'Vincom Grand Park',
      initialFloorName: 'Tầng G',
      demoSender: (_) async {},
    ),
    'incidents': () => VisitorIncidentListPage(source: Reports()),
    'incident-detail': () =>
        VisitorIncidentDetailPage(reportId: 'r1', source: Reports()),
  };
  for (final entry in pages.entries) {
    for (final config in [
      (const Size(393, 852), 1.0),
      (const Size(320, 640), 2.0),
      (const Size(740, 360), 1.0),
    ]) {
      testWidgets('${entry.key} fits ${config.$1} at ${config.$2}', (t) async {
        t.view.physicalSize = config.$1;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        await show(t, entry.value(), scale: config.$2);
        expect(t.takeException(), isNull);
        if (config.$2 == 1 && config.$1.width == 393) {
          await t.runAsync(() async {
            final boundary = t.renderObject<RenderRepaintBoundary>(
              find.byKey(const ValueKey('batch10-14')),
            );
            final picture = await boundary.toImage(pixelRatio: 2);
            final bytes = await picture.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final file = File('build/batch10-14-preview/${entry.key}.png');
            await file.parent.create(recursive: true);
            await file.writeAsBytes(bytes!.buffer.asUint8List());
            picture.dispose();
          });
        }
      });
    }
  }

  testWidgets(
    'review report uses backend reason, blocks duplicate, closes after success',
    (t) async {
      final source = _ReviewReports()..wait = Completer<void>();
      await show(
        t,
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showVisitorReviewReportSheet(
                context,
                reviewId: 'r-other',
                source: source,
              ),
              child: const Text('Mở'),
            ),
          ),
        ),
      );
      await t.tap(find.text('Mở'));
      await t.pumpAndSettle();
      expect(
        t
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Gửi báo cáo'),
            )
            .onPressed,
        isNull,
      );
      await t.tap(find.text('Thông tin sai sự thật'));
      await t.enterText(find.byType(TextField), 'Nội dung chưa chính xác');
      await t.ensureVisible(find.text('Gửi báo cáo'));
      await t.pumpAndSettle();
      await t.tap(find.text('Gửi báo cáo'));
      await t.pump();
      expect(source.calls, 1);
      expect(source.id, 'r-other');
      expect(source.reason, 'FALSE_INFO');
      expect(source.note, 'Nội dung chưa chính xác');
      expect(
        t
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Đang gửi…'),
            )
            .onPressed,
        isNull,
      );
      source.wait!.complete();
      await t.pumpAndSettle();
      expect(find.byType(ReviewReportSheet), findsNothing);
    },
  );

  testWidgets('failed review report keeps reason and note for retry', (
    t,
  ) async {
    final source = _ReviewReports()..fail = true;
    await show(
      t,
      Scaffold(
        body: ReviewReportSheet(reviewId: 'r', source: source),
      ),
    );
    await t.tap(find.text('Spam'));
    await t.enterText(find.byType(TextField), 'Gửi trùng nhiều lần');
    await t.ensureVisible(find.text('Gửi báo cáo'));
    await t.pumpAndSettle();
    await t.tap(find.text('Gửi báo cáo'));
    await t.pumpAndSettle();
    expect(
      find.text('Chưa gửi được báo cáo. Vui lòng thử lại.'),
      findsOneWidget,
    );
    expect(
      t.widget<TextField>(find.byType(TextField)).controller!.text,
      'Gửi trùng nhiều lần',
    );
    expect(source.reason, 'SPAM');
  });

  testWidgets('public review menu opens the exact target report sheet', (
    t,
  ) async {
    await show(
      t,
      const Scaffold(
        body: BuildingReviewTile(
          review: BuildingReview(
            id: 'public-review',
            name: 'Khách',
            initials: 'K',
            dateLabel: '30/10',
            stars: 4,
            comment: 'Không gian thoáng',
          ),
        ),
      ),
    );
    await t.tap(find.byTooltip('Tùy chọn đánh giá'));
    await t.pumpAndSettle();
    await t.tap(find.text('Báo cáo đánh giá'));
    await t.pumpAndSettle();
    expect(
      t.widget<ReviewReportSheet>(find.byType(ReviewReportSheet)).reviewId,
      'public-review',
    );
  });

  testWidgets(
    'save removal failure preserves item and retry removes after success',
    (t) async {
      final source = FakeFavoritesSource(pois: [_poi]);
      await show(
        t,
        SavedPlacesPage(
          onBuilding: (_) {},
          onExplore: () {},
          favorites: source,
        ),
      );
      source.failure = StateError('offline');
      await t.tap(find.byTooltip('Bỏ lưu Highlands Coffee'));
      await t.pumpAndSettle();
      expect(find.text('Highlands Coffee'), findsOneWidget);
      source.failure = null;
      await t.tap(find.byTooltip('Bỏ lưu Highlands Coffee'));
      await t.pumpAndSettle();
      expect(find.text('Highlands Coffee'), findsNothing);
      expect(source.pois, isEmpty);
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
    },
  );

  testWidgets(
    'notification preference controls stay behind settings and use actual keys',
    (t) async {
      final source = FakeNotificationSource();
      await show(
        t,
        VisitorPreviewSettingsPage(
          notifications: true,
          notificationSource: source,
        ),
      );
      expect(find.byType(Switch), findsNothing);
      await t.tap(find.byTooltip('Tùy chọn nhận thông báo'));
      await t.pumpAndSettle();
      expect(find.byType(Switch), findsNWidgets(5));
      await t.tap(find.byType(Switch).first);
      await t.pumpAndSettle();
      expect((await source.preferences())['EVENT'], isFalse);
    },
  );

  testWidgets('feedback remains nonblocking and dismisses on schedule', (
    t,
  ) async {
    var taps = 0;
    await show(
      t,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () {
              taps++;
              AppTopNotification.showSuccess(context, 'Đã lưu thay đổi');
            },
            child: const Text('Lưu'),
          ),
        ),
      ),
    );
    await t.tap(find.text('Lưu'));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Đã lưu thay đổi'), findsOneWidget);
    await t.tap(find.text('Lưu'));
    await t.pump(const Duration(milliseconds: 400));
    expect(taps, 2);
    expect(find.text('Đã lưu thay đổi'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(find.text('Đã lưu thay đổi'), findsNothing);
  });

  testWidgets(
    'failed inbox is an error, not an empty success, and retry recovers',
    (t) async {
      final source = _OfflineNotifications();
      await show(
        t,
        VisitorPreviewSettingsPage(
          notifications: true,
          notificationSource: source,
        ),
      );
      expect(find.text('Không thể kết nối'), findsOneWidget);
      expect(find.text('Chưa có thông báo'), findsNothing);
      source.fail = false;
      await t.tap(find.text('Thử lại'));
      await t.pumpAndSettle();
      expect(find.text('Không thể kết nối'), findsNothing);
      expect(find.text('Chưa có thông báo'), findsOneWidget);
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
    },
  );

  testWidgets('submitted report stays open without offering a fake report ID', (
    t,
  ) async {
    var sends = 0;
    await show(
      t,
      IncidentReportPage(
        buildingId: 'b',
        initialLocation: const IncidentLocation(
          buildingId: 'b',
          floorId: 'f',
          floorName: 'Tầng 1',
          x: 10,
          y: 20,
        ),
        demoSender: (_) async {
          sends++;
        },
      ),
    );
    await t.ensureVisible(find.text('Chọn loại sự cố'));
    await t.pumpAndSettle();
    await t.tap(find.text('Chọn loại sự cố'));
    await t.pumpAndSettle();
    await t.tap(find.text('Thiết bị hỏng'));
    await t.pumpAndSettle();
    await t.enterText(
      find.byKey(const ValueKey('incident-description')),
      'Cửa đang đóng',
    );
    await t.tap(find.text('Gửi báo cáo'));
    await t.pumpAndSettle();
    expect(sends, 1);
    expect(find.text('Xem báo cáo'), findsNothing);
    expect(find.byType(IncidentReportPage), findsOneWidget);
    expect(find.text('Đã gửi báo cáo'), findsOneWidget);
    expect(find.text('Gửi báo cáo'), findsNothing);
  });
}
