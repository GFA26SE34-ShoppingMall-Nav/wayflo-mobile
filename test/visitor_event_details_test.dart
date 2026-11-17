import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_event.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_event_details_page.dart';

void main() {
  testWidgets(
    'secondary calendar button keeps contrast under the production theme',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: DashVisitorTheme.themeData(ThemeData()),
          home: Scaffold(
            body: WayFloButton(
              label: 'Lưu vào lịch',
              icon: Icons.calendar_month_outlined,
              tone: WayFloButtonTone.secondary,
              onPressed: () {},
            ),
          ),
        ),
      );
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      final style = button.style!;
      expect(style.backgroundColor!.resolve({}), WayFloTokens.bgPrimary);
      expect(style.foregroundColor!.resolve({}), WayFloTokens.brandBlue);
      const child = SizedBox();
      expect(
        style.backgroundBuilder!(
          tester.element(find.byType(FilledButton)),
          {},
          child,
        ),
        same(child),
      );
      expect(find.text('Lưu vào lịch'), findsOneWidget);
      expect(find.byIcon(Icons.calendar_month_outlined), findsOneWidget);
    },
  );
  for (final poiId in [null, 'poi-123']) {
    testWidgets('Detail action matches destination $poiId at large text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!,
          ),
          home: VisitorEventDetailsPage(
            event: VisitorEvent(
              title: 'Triển lãm ảnh Sài Gòn xưa và nay',
              building: 'Wayflo Demo Mall',
              buildingId: 'mall-1',
              poiId: poiId,
              location: poiId == null ? 'Tại tòa nhà' : 'Phòng tranh · Tầng 2',
              schedule: 'Lịch sự kiện',
              description: 'Nội dung từ API',
              isOngoing: true,
              icon: Icons.event,
              startTime: DateTime(2026, 10, 20, 18),
              endTime: DateTime(2026, 10, 27, 18),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byTooltip('Quay lại'), findsOneWidget);
      expect(find.text('Triển lãm ảnh Sài Gòn xưa và nay'), findsOneWidget);
      expect(find.text('Đến sự kiện'), findsNothing);
      expect(find.text('20/10 · 18:00 — 27/10 · 18:00'), findsOneWidget);
      expect(find.text('Giới thiệu'), findsOneWidget);
      expect(find.text('Thông tin sự kiện'), findsNothing);
      expect(find.text('Chỉ đường'), findsOneWidget);
      expect(find.text('Lưu vào lịch'), findsOneWidget);
      if (poiId != null) {
        expect(find.text('Phòng tranh · Tầng 2'), findsOneWidget);
        expect(find.byIcon(Icons.location_on_outlined), findsOneWidget);
      } else {
        expect(find.text('Wayflo Demo Mall'), findsOneWidget);
        expect(find.text('Khu vực chung của tòa nhà'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
