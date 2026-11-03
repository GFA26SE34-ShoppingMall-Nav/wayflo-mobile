import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_event.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_event_details_page.dart';

void main() {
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
      expect(find.text('Chi tiết sự kiện'), findsOneWidget);
      expect(find.text('Đến sự kiện'), findsNothing);
      expect(find.text('20/10 · 18:00 — 27/10 · 18:00'), findsOneWidget);
      expect(find.text('Giới thiệu'), findsOneWidget);
      expect(find.text('Thông tin sự kiện'), findsNothing);
      expect(find.text('Chỉ đường đến sự kiện'), findsOneWidget);
      expect(find.byTooltip('Lưu vào lịch'), findsOneWidget);
      if (poiId != null) {
        expect(find.text('Phòng tranh · Tầng 2'), findsOneWidget);
        expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
      } else {
        expect(find.text('Wayflo Demo Mall'), findsOneWidget);
        expect(find.text('Khu vực chung của tòa nhà'), findsOneWidget);
        expect(
          find.text(
            'Sự kiện được tổ chức tại tòa nhà, chưa gắn vị trí POI cụ thể.',
          ),
          findsOneWidget,
        );
      }
      expect(tester.takeException(), isNull);
    });
  }
}
