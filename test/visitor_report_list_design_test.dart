import 'package:wayflo_mobile/core/widgets/wayflo_network_image.dart';
import 'visitor_reviews_flow_test.dart' as review_fixtures;
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/features/incidents/presentation/visitor_incident_pages.dart';
import 'visitor_incident_pages_test.dart' as fixtures;

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Ahem',
    )..addFont(rootBundle.load('assets/fonts/Geist-Regular.ttf'))).load();
    final fonts = FontLoader('Geist');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      fonts.addFont(rootBundle.load('assets/fonts/Geist-$weight.ttf'));
    }
    await fonts.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final large in [false, true]) {
    testWidgets('report mockup and all status filters work large=$large', (
      t,
    ) async {
      t.view.physicalSize = large ? const Size(320, 640) : const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final source = fixtures.Reports();
      source.report = {
        ...source.report,
        'buildingName': 'WayFlo Mall',
        'category': 'LOST_AND_FOUND',
        'description': '12h37 test',
        'createdAt': '2026-11-22T00:37:00',
        'location': {'floorName': 'Tầng 1'},
      };
      final capture = GlobalKey();
      await t.pumpWidget(
        MaterialApp(
          theme: DashVisitorTheme.themeData(
            ThemeData(fontFamily: 'Geist'),
            modern: true,
          ).copyWith(textTheme: ThemeData(fontFamily: 'Geist').textTheme),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(large ? 2 : 1)),
            child: RepaintBoundary(key: capture, child: child!),
          ),
          home: VisitorIncidentListPage(source: source),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      if (!large) {
        await t.runAsync(() async {
          await precacheImage(
            const AssetImage('assets/backgrounds/entry/approved-sky-top.png'),
            t.element(find.byType(VisitorIncidentListPage)),
          );
          await precacheImage(
            const AssetImage(
              'assets/backgrounds/entry/approved-sky-bottom.png',
            ),
            t.element(find.byType(VisitorIncidentListPage)),
          );
        });
        await t.pumpAndSettle();
        final boundary =
            capture.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final image = (await t.runAsync(
          () => boundary.toImage(pixelRatio: 2),
        ))!;
        final bytes = await t.runAsync(
          () => image.toByteData(format: ui.ImageByteFormat.png),
        );
        await t.runAsync(() async {
          await Directory('dist').create(recursive: true);
          await File(
            'dist/report-list-design.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
        });
        image.dispose();
      }
      for (final status in [
        'SUBMITTED',
        'IN_PROGRESS',
        'RESOLVED',
        'REJECTED',
        'CANCELLED',
        '',
      ]) {
        final option = find.byKey(ValueKey('report-status-$status'));
        await t.ensureVisible(option);
        await t.pumpAndSettle();
        await t.tap(option);
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: status);
        if (status != 'SUBMITTED' && status.isNotEmpty) {
          final empty = find.text('Không có báo cáo phù hợp');
          await t.ensureVisible(empty);
          expect(empty, findsOneWidget);
        }
      }
      expect(
        source.pages,
        [0],
        reason: 'Changing local filters must preserve loaded history',
      );
      await t.ensureVisible(find.text('12h37 test'));
      expect(find.text('WayFlo Mall'), findsOneWidget);
      expect(find.text('Tầng 1'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
  for (final poi in [false, true]) {
    testWidgets(
      'incident logo follows POI assignment poi=$poi with photo strip',
      (t) async {
        final source = fixtures.Reports();
        source.report = {
          ...source.report,
          'buildingLogoUrl': 'https://example.com/building.png',
          'location': {
            'floorName': 'Tầng 1',
            'poiId': poi ? 'p1' : null,
            'poiName': 'Uniqlo',
            'poiLogoUrl': 'https://example.com/poi.png',
          },
          'photoUrls': [
            'https://example.com/1.jpg',
            'https://example.com/2.jpg',
          ],
        };
        await fixtures.showPage(
          t,
          VisitorIncidentListPage(source: source),
          scale: 2,
        );
        expect(t.takeException(), isNull);
        await t.scrollUntilVisible(
          find.text(poi ? 'Uniqlo' : 'Demo Mall'),
          180,
          scrollable: find.byType(Scrollable).first,
        );
        await t.pumpAndSettle();
        final logos = t
            .widgetList<WayFloNetworkImage>(find.byType(WayFloNetworkImage))
            .where((image) => image.isLogo);
        expect(
          logos.single.url,
          poi
              ? 'https://example.com/poi.png'
              : 'https://example.com/building.png',
        );
        await t.ensureVisible(find.text('2 ảnh hiện trường'));
        await t.pumpAndSettle();
        expect(find.text('2 ảnh hiện trường'), findsOneWidget);
        expect(find.byIcon(Icons.build_outlined), findsNothing);
      },
    );
  }
  testWidgets(
    'review reports display target and reported content separately from own note',
    (t) async {
      final source = ReportReviews();
      await fixtures.showPage(
        t,
        VisitorIncidentListPage(
          source: fixtures.Reports(),
          reviewSource: source,
        ),
        scale: 2,
      );
      await t.tap(find.text('Đánh giá'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      for (final label in [
        'Uniqlo',
        'Đánh giá bị báo cáo',
        '“Nội dung bị báo cáo”',
        'Ghi chú của bạn',
        'Ghi chú người gửi',
      ]) {
        await t.scrollUntilVisible(
          find.text(label),
          120,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(label), findsOneWidget);
      }
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('render review report status bar', (t) async {
    final capture = GlobalKey();
    await t.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        theme: DashVisitorTheme.themeData(
          ThemeData(fontFamily: 'Geist'),
          modern: true,
        ).copyWith(textTheme: ThemeData(fontFamily: 'Geist').textTheme),
        home: RepaintBoundary(
          key: capture,
          child: VisitorIncidentListPage(
            source: fixtures.Reports(),
            reviewSource: ReportReviews(),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Đánh giá'));
    await t.pumpAndSettle();
    await t.runAsync(() async {
      for (final name in ['top', 'bottom']) {
        await precacheImage(
          AssetImage('assets/backgrounds/entry/approved-sky-$name.png'),
          capture.currentContext!,
        );
      }
    });
    await t.pumpAndSettle();
    final boundary =
        capture.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = (await t.runAsync(() => boundary.toImage(pixelRatio: 2)))!;
    final bytes = await t.runAsync(
      () => image.toByteData(format: ui.ImageByteFormat.png),
    );
    await t.runAsync(
      () => File(
        'dist/review-report-list-design.png',
      ).writeAsBytes(bytes!.buffer.asUint8List()),
    );
    image.dispose();
    expect(t.takeException(), isNull);
  });

  testWidgets('review status filters stay independent from incident filters', (
    t,
  ) async {
    await fixtures.showPage(
      t,
      VisitorIncidentListPage(
        source: fixtures.Reports(),
        reviewSource: ReportReviews(),
      ),
    );
    Future<void> choose(String code) async {
      final option = find.byKey(ValueKey('report-status-$code'));
      await t.ensureVisible(option);
      await t.pumpAndSettle();
      await t.tap(option);
      await t.pumpAndSettle();
    }

    await choose('RESOLVED');
    expect(find.text('Không có báo cáo phù hợp'), findsOneWidget);
    await t.ensureVisible(find.text('Đánh giá'));
    await t.tap(find.text('Đánh giá'));
    await t.pumpAndSettle();
    expect(find.text('Uniqlo'), findsOneWidget);
    await choose('PENDING');
    expect(find.text('Không có báo cáo phù hợp'), findsOneWidget);
    await choose('DISMISSED');
    expect(find.text('Không có báo cáo phù hợp'), findsOneWidget);
    await choose('ACCEPTED');
    expect(find.text('Uniqlo'), findsOneWidget);
    await t.ensureVisible(find.text('Sự cố'));
    await t.tap(find.text('Sự cố'));
    await t.pumpAndSettle();
    expect(find.text('Không có báo cáo phù hợp'), findsOneWidget);
    await choose('');
    expect(find.text('Demo Mall'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}

class ReportReviews extends review_fixtures.FakeReviews {
  @override
  Future<List<Map<String, dynamic>>> myReports({
    int page = 0,
    int size = 20,
  }) async => [
    {
      'reportId': 'flag1',
      'reason': 'FALSE_INFO',
      'status': 'ACCEPTED',
      'note': 'Ghi chú người gửi',
      'reportedAt': '2026-11-25T15:10:00Z',
      'handledAt': '2026-11-25T16:00:00Z',
      'review': {
        ...review_fixtures.review,
        'poiName': 'Uniqlo',
        'content': 'Nội dung bị báo cáo',
      },
    },
  ];
}
