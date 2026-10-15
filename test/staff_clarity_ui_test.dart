import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/core/widgets/app_bottom_navigation.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_home_page.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_operations_page.dart';
import 'staff_ui_test.dart' as fixtures;
import 'support/fake_block_source.dart';
import 'support/fake_map_source.dart';

void main() {
  testWidgets(
    'Overview explains disabled handover and uses truthful destinations',
    (t) async {
      final source = fixtures.FakeStaff()..data = [];
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: StaffHomePage(source: source, clock: () => fixtures.today),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Hôm nay chưa có ca trực'), findsOneWidget);
      final action = t.widget<TextButton>(
        find.widgetWithText(TextButton, 'Tạo bàn giao'),
      );
      expect(action.onPressed, isNull);
      expect(find.text('Khả dụng khi bạn đang trong ca trực'), findsOneWidget);
      await t.scrollUntilVisible(find.text('Chặn tạm thời'), 200);
      expect(find.text('Bản demo · Chưa có API vận hành'), findsNothing);
      expect(find.text('Địa điểm trong tòa nhà'), findsOneWidget);
      expect(source.starts, 0);
      expect(source.creates, 0);
    },
  );

  testWidgets('Shift filter is compact and handover copy has no API jargon', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: StaffHomePage(
          source: fixtures.FakeStaff(),
          clock: () => fixtures.today,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(
      find.descendant(
        of: find.byType(AppBottomNavigation),
        matching: find.text('Ca trực'),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    await t.tap(find.text('Tất cả loại ca'));
    await t.pumpAndSettle();
    await t.tap(
      find.byWidgetPredicate(
        (w) => w is CheckedPopupMenuItem<String> && w.value == 'MORNING',
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('1 ca trực'), findsOneWidget);
    await t.tap(
      find.descendant(
        of: find.byType(AppBottomNavigation),
        matching: find.text('Bàn giao'),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Biên bản theo ca'), findsOneWidget);
    expect(find.textContaining('API dành riêng'), findsNothing);
  });

  for (final size in [const Size(320, 640), const Size(740, 360)]) {
    testWidgets('Temporary blocks use compact floor filter and fit $size', (
      t,
    ) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: StaffOperationsPage(
            building: fixtures.testBuilding,
            accountId: 'me',
            onMap: () {},
            blocks: FakeBlockSource(blocks: [block()]),
            map: FakeMapSource(),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Chặn tạm thời'), findsOneWidget);
      expect(find.text('Tất cả tầng'), findsOneWidget);
      expect(find.text('Báo cáo tại POI thật'), findsNothing);
      expect(t.takeException(), isNull);
    });
  }
}
