import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_events_page.dart';

void main() {
  testWidgets('Events filter and show details with an honest demo label', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: VisitorEventsPage(events: visitorDemoEvents)),
    );
    expect(find.textContaining('Chưa có nguồn dữ liệu'), findsOneWidget);
    expect(find.text('3 sự kiện'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNWidgets(3));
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
    await tester.tap(find.widgetWithText(ChoiceChip, 'Đang diễn ra'));
    await tester.pumpAndSettle();
    expect(find.text('1 sự kiện'), findsOneWidget);
    expect(find.text('Workshop sáng tạo'), findsNothing);
    await tester.ensureVisible(find.text('Cuối tuần âm nhạc'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cuối tuần âm nhạc'));
    await tester.pumpAndSettle();
    expect(find.text('Sân khấu tại sảnh trung tâm'), findsOneWidget);
    expect(find.text('Chi tiết sự kiện'), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    await tester.pageBack();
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
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cuối tuần âm nhạc'));
      await tester.pumpAndSettle();
      expect(find.text('Sân khấu tại sảnh trung tâm'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
