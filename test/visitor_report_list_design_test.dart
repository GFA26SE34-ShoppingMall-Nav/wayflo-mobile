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
        'Chờ tiếp nhận',
        'Đang xử lý',
        'Đã xử lý',
        'Không tiếp nhận',
        'Đã hủy',
        'Tất cả trạng thái',
      ]) {
        final filter = find.byTooltip('Lọc trạng thái báo cáo');
        await t.ensureVisible(filter);
        await t.pumpAndSettle();
        await t.tap(filter);
        await t.pumpAndSettle();
        final option = find.widgetWithText(PopupMenuItem<String>, status);

        await t.tap(option);
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: status);
        if (status != 'Chờ tiếp nhận' && status != 'Tất cả trạng thái') {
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
      expect(find.text('WayFlo Mall · Tầng 1'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
