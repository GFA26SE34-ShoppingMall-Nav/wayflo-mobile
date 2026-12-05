import 'dart:io';
import 'package:wayflo_mobile/core/widgets/continuous_page_background.dart';
import 'dart:ui' as ui;
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:wayflo_mobile/core/network/wayflo_image_cache.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/features/incidents/presentation/incident_report_page.dart';
import 'package:wayflo_mobile/features/incidents/presentation/visitor_incident_pages.dart';
import 'package:wayflo_mobile/features/incidents/data/incident_location.dart';
import 'visitor_incident_pages_test.dart' show Reports;

class _FixtureCache extends Fake implements BaseCacheManager {
  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool withProgress = false,
  }) => Stream<FileResponse>.error(StateError('Fixture image unavailable'));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    WayFloImageCache.testManager = _FixtureCache();
  });
  tearDown(() {
    WayFloImageCache.testManager = null;
  });
  setUpAll(() async {
    for (final name in ['Roboto', 'Geist', 'Ahem']) {
      await (FontLoader(
        name,
      )..addFont(rootBundle.load('assets/fonts/Geist-Regular.ttf'))).load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final config in [
    (const Size(393, 852), 1.0),
    (const Size(320, 640), 2.0),
    (const Size(740, 360), 1.3),
  ]) {
    testWidgets(
      'report detail gallery and note stay usable ${config.$1}/${config.$2}',
      (t) async {
        t.view.physicalSize = config.$1;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final source = Reports();
        final note = List.filled(
          8,
          'Cạnh thang cuốn, gần cửa ra vào phía Đông.',
        ).join(' ');
        source.report.addAll({
          'buildingName': 'WayFlo Mall',
          'category': 'CLEANLINESS',
          'location': {'floorName': 'Tầng 1', 'note': note},
          'photoUrls': [
            'assets/backgrounds/entry/atrium-light-landscape.png',
            'assets/images/sky_glass/facade.png',
            'assets/images/sky_glass/coffee.png',
          ],
        });
        await t.pumpWidget(
          _app(
            VisitorIncidentDetailPage(reportId: 'r1', source: source),
            config.$2,
          ),
        );
        await t.pumpAndSettle();
        expect(find.byIcon(Icons.cleaning_services_outlined), findsNothing);
        expect(find.text('WayFlo Mall · Tầng 1'), findsOneWidget);
        expect(find.text('1/3'), findsOneWidget);
        await t.ensureVisible(find.byType(PageView));
        await t.pumpAndSettle();
        final gallery = t
            .state<ScrollableState>(
              find
                  .descendant(
                    of: find.byType(PageView),
                    matching: find.byType(Scrollable),
                  )
                  .first,
            )
            .position;
        gallery.jumpTo(gallery.viewportDimension);
        await t.pumpAndSettle();
        expect(find.text('2/3'), findsOneWidget);
        await t.ensureVisible(find.text('Xem thêm'));
        await t.pumpAndSettle();
        await t.ensureVisible(find.text('Xem thêm'));
        await t.tap(find.text('Xem thêm'));
        await t.pumpAndSettle();
        expect(find.text('Thu gọn'), findsOneWidget);
        await t.ensureVisible(find.text('Thu gọn'));
        await t.pumpAndSettle();
        await t.ensureVisible(find.text('Thu gọn'));
        await t.tap(find.text('Thu gọn'));
        await t.pumpAndSettle();
        if (config.$2 == 1) {
          gallery.jumpTo(0);
          await t.ensureVisible(find.text('Vệ sinh'));
          await t.pumpAndSettle();
          await _capture(t, 'incident-detail-approved');
        }
        expect(t.takeException(), isNull);
      },
    );
    testWidgets(
      'report creation keeps required fields and no 1000 cap ${config.$1}/${config.$2}',
      (t) async {
        t.view.physicalSize = config.$1;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        await t.pumpWidget(
          _app(
            IncidentReportPage(
              buildingId: 'b',
              buildingName: 'WayFlo Mall',
              initialLocation: const IncidentLocation(
                buildingId: 'b',
                floorId: 'f',
                floorName: 'Tầng 1',
                x: 1,
                y: 2,
              ),
              demoSender: (_) async {},
            ),
            config.$2,
          ),
        );
        await t.pumpAndSettle();
        await t.ensureVisible(
          find.byKey(const ValueKey('incident-description')),
        );
        await t.enterText(
          find.byKey(const ValueKey('incident-description')),
          'a' * 1100,
        );
        expect(
          t
              .widget<TextFormField>(
                find.byKey(const ValueKey('incident-description')),
              )
              .controller!
              .text
              .length,
          1100,
        );
        expect(find.textContaining('/1000'), findsNothing);
        await t.enterText(
          find.byKey(const ValueKey('incident-description')),
          'Sàn cạnh thang cuốn bị đổ nước, khá trơn. Nhờ tòa nhà kiểm tra và vệ sinh khu vực này.',
        );
        if (config.$2 == 1) {
          FocusManager.instance.primaryFocus?.unfocus();
          await t.ensureVisible(find.text('Vị trí xảy ra sự cố'));
          await t.pumpAndSettle();
          await _capture(t, 'incident-create-approved');
        }
        expect(t.takeException(), isNull);
      },
    );
  }
}

Widget _app(Widget page, double scale) => MaterialApp(
  theme: AppTheme.light.copyWith(
    textTheme: AppTheme.light.textTheme.apply(fontFamily: 'Geist'),
    primaryTextTheme: AppTheme.light.primaryTextTheme.apply(
      fontFamily: 'Geist',
    ),
  ),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: child!,
  ),
  home: RepaintBoundary(
    key: const ValueKey('report-preview'),
    child: ContinuousPageBackground(child: page),
  ),
);
Future<void> _capture(WidgetTester t, String name) async {
  final boundary = t.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('report-preview')),
  );
  await t.runAsync(() async {
    final picture = await boundary.toImage(pixelRatio: 1);
    final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
    await File('build/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
    picture.dispose();
  });
}
