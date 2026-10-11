import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/staff/data/staff_block_demo.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_operations_page.dart';

const building = BuildingModel(
  id: 'b',
  name: 'Tòa nhà kiểm thử',
  address: '',
  latitude: 10,
  longitude: 106,
);
Future<void> tap(WidgetTester tester, Finder f) async {
  await tester.pumpAndSettle();
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  test('Demo data has distinct locations and honest pending-open state', () {
    final cases = createStaffBlockDemos();
    expect(cases.length, 6);
    expect(cases.map((c) => c.area.id).toSet().length, 6);
    expect(cases.where((c) => c.isBlocked).length, 4);
    expect(cases.where((c) => c.pending).length, 2);
    expect(
      cases.every(
        (c) => c.area.position.isNotEmpty && c.area.alternative.isNotEmpty,
      ),
      isTrue,
    );
    expect(
      cases
          .firstWhere((c) => c.status == DemoBlockStatus.pendingOpen)
          .isBlocked,
      isTrue,
    );
  });
  testWidgets('List filters by floor/status and shows exact POI landmarks', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: StaffOperationsPage(building: building, onMap: () {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Trước Phở 24'), findsOneWidget);
    await tap(tester, find.widgetWithText(ChoiceChip, 'Tầng 2'));
    expect(find.text('Trước Phở 24'), findsNothing);
    expect(find.text('Trước Nhà sách Fahasa'), findsOneWidget);
    await tap(tester, find.widgetWithText(ChoiceChip, 'Đã mở lại'));
    expect(find.text('Không có khu vực phù hợp với bộ lọc.'), findsOneWidget);
    await tap(tester, find.widgetWithText(ChoiceChip, 'Tất cả tầng'));
    expect(find.text('Trước WC khu B'), findsOneWidget);
  });
  testWidgets('Detail identifies segment, exact position and alternate route', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: StaffOperationsPage(building: building, onMap: () {}),
      ),
    );
    await tap(tester, find.text('Trước Phở 24'));
    expect(find.text('Mốc đầu'), findsOneWidget);
    expect(find.text('Mốc cuối'), findsOneWidget);
    expect(find.text(staffDemoAreas.first.position), findsOneWidget);
    await tester.ensureVisible(find.text(staffDemoAreas.first.alternative));
    await tester.pumpAndSettle();
    expect(find.text(staffDemoAreas.first.alternative), findsOneWidget);
  });
  testWidgets(
    'Open proposal preserves entered content, remains pending, never opens route',
    (tester) async {
      var maps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: StaffOperationsPage(building: building, onMap: () => maps++),
        ),
      );
      await tap(tester, find.text('Trước Phở 24'));
      await tap(tester, find.text('Đề xuất mở lại đoạn này'));
      await tap(tester, find.text('Xem trước đề xuất mẫu'));
      expect(
        find.text('Vui lòng nhập lý do / kết quả kiểm tra.'),
        findsOneWidget,
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'Đã xử lý nước và kiểm tra sàn khô.',
      );
      await tap(tester, find.byType(CheckboxListTile));
      await tap(tester, find.text('Xem trước đề xuất mẫu'));
      expect(find.textContaining('Chưa gửi cho quản lý'), findsOneWidget);
      await tap(tester, find.text('Sửa tiếp'));
      expect(find.text('Đã xử lý nước và kiểm tra sàn khô.'), findsOneWidget);
      await tap(tester, find.text('Xem trước đề xuất mẫu'));
      await tap(tester, find.text('Thêm vào demo'));
      expect(find.text('Chờ duyệt mở lại · Demo'), findsNWidgets(2));
      expect(maps, 0);
      await tap(tester, find.widgetWithText(ChoiceChip, 'Đang chặn'));
      expect(find.text('Trước Phở 24'), findsOneWidget);
    },
  );
  testWidgets(
    'Selection excludes blocked and pending areas from new block request',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: StaffOperationsPage(building: building, onMap: () {}),
        ),
      );
      await tap(tester, find.text('Tạo đề xuất chặn / mở lại'));
      await tap(tester, find.text('Chọn tầng & đoạn trước POI'));
      expect(find.text('Tầng 1 · Trước Phở 24'), findsNothing);
      expect(find.text('Tầng 2 · Trước Miniso'), findsOneWidget);
      await tap(tester, find.text('Tầng 2 · Trước Miniso'));
      expect(find.text(staffDemoAreas.last.position), findsOneWidget);
      await tap(tester, find.text('Xem trước đề xuất mẫu'));
      expect(
        find.text('Chọn giờ bắt đầu và dự kiến kết thúc trong hôm nay.'),
        findsOneWidget,
      );
    },
  );
  for (final size in [const Size(320, 640), const Size(740, 360)]) {
    testWidgets('Block screens fit $size with larger text', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Widget app(Widget child) => MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: child,
      );
      await tester.pumpWidget(
        app(StaffOperationsPage(building: building, onMap: () {})),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tap(tester, find.text('Trước Phở 24'));
      expect(tester.takeException(), isNull);
      await tap(tester, find.text('Đề xuất mở lại đoạn này'));
      expect(tester.takeException(), isNull);
      await tap(tester, find.text('Xem trước đề xuất mẫu'));
      expect(tester.takeException(), isNull);
    });
  }
}
