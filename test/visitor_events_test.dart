import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_events_page.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Geist',
    )..addFont(rootBundle.load('assets/fonts/Geist-Regular.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  testWidgets('event category sheet preserves every explicit event icon', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const MaterialApp(home: VisitorEventsPage(events: visitorDemoEvents)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mọi loại'));
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    for (final entry in const {
      'Giải trí': Icons.confirmation_number_outlined,
      'Khuyến mãi': Icons.local_offer_outlined,
      'Triển lãm': Icons.image_outlined,
      'Workshop': Icons.palette_outlined,
      'Khai trương': Icons.storefront_outlined,
      'Cộng đồng': Icons.groups_outlined,
    }.entries) {
      final label = find.descendant(of: sheet, matching: find.text(entry.key));
      final tile = find
          .ancestor(of: label, matching: find.byType(InkWell))
          .first;
      expect(
        find.descendant(of: tile, matching: find.byIcon(entry.value)),
        findsOneWidget,
        reason: entry.key,
      );
    }
    await tester.tap(
      find.descendant(of: sheet, matching: find.text('Workshop')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('upcoming empty state matches the event filter', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: RepaintBoundary(
          key: const ValueKey('events-preview'),
          child: VisitorEventsPage(events: [visitorDemoEvents.first]),
        ),
      ),
    );
    expect(find.byType(WayFloFilterDropdown<String>), findsNothing);
    expect(find.text('Khám phá nhanh'), findsOneWidget);
    await tester.tap(find.text('Sắp diễn ra'));
    await tester.pumpAndSettle();
    expect(find.text('0 sự kiện'), findsOneWidget);
    expect(find.text('Chưa có sự kiện').hitTestable(), findsOneWidget);
    expect(find.text('Hãy chọn bộ lọc khác để khám phá thêm.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    if (const bool.fromEnvironment('EVENTS_PREVIEW')) {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('events-preview')),
      );
      await tester.runAsync(() async {
        final capture = await boundary.toImage(pixelRatio: 2);
        final bytes = await capture.toByteData(format: ui.ImageByteFormat.png);
        await File(
          'build/events-preview.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        capture.dispose();
      });
    }
  });
  testWidgets('Events filter and show details with an honest demo label', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: VisitorEventsPage(events: visitorDemoEvents)),
    );
    expect(find.textContaining('Chưa có nguồn dữ liệu'), findsNothing);
    expect(find.text('3 sự kiện'), findsOneWidget);
    expect(find.text('Sắp diễn ra'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'khong tim thay');
    await tester.pumpAndSettle();
    expect(find.text('0 sự kiện'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    expect(find.text('Tải lại sự kiện'), findsNothing);
    expect(
      tester.widget<AppBar>(find.byType(AppBar)).backgroundColor,
      Colors.transparent,
    );
    await tester.tap(find.text('Đang diễn ra').first);
    await tester.pumpAndSettle();
    expect(find.text('1 sự kiện'), findsOneWidget);
    expect(find.text('Workshop sáng tạo'), findsNothing);
    await tester.ensureVisible(find.text('Cuối tuần âm nhạc'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cuối tuần âm nhạc'));
    await tester.pumpAndSettle();
    expect(find.text('Vincom Mega Mall Grand Park'), findsOneWidget);
    expect(find.text('Giới thiệu'), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();
    expect(find.text('Sân khấu tại sảnh trung tâm'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(320, 640), const Size(740, 360)]) {
    testWidgets('Events fit $size with large text', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: const VisitorEventsPage(events: visitorDemoEvents),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Cuối tuần âm nhạc'),
        100,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cuối tuần âm nhạc'));
      await tester.pumpAndSettle();
      expect(find.text('Vincom Mega Mall Grand Park'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
