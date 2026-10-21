import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/core/widgets/app_bottom_navigation.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_home_page.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_operations_page.dart';
import 'staff_ui_test.dart' as fixtures;
import 'support/fake_block_source.dart';
import 'support/fake_map_source.dart';
import 'package:wayflo_mobile/features/staff/data/staff_source.dart';
import 'package:wayflo_mobile/features/staff/presentation/reference_staff_widgets.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_shift_pages.dart';

void main() {
  for (final scale in [1.0, 1.6]) {
    testWidgets('account content refresh preserves staff navigation $scale', (
      t,
    ) async {
      t.view.physicalSize = const Size(360, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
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
          matching: find.text('Tôi'),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Nhân viên tòa nhà'), findsOneWidget);
      expect(find.text('Cài đặt tài khoản'), findsOneWidget);
      expect(find.text('Tòa nhà phụ trách'), findsOneWidget);
      for (final label in [
        'Tổng quan',
        'Sự cố',
        'Ca trực',
        'Bàn giao',
        'Tôi',
      ]) {
        expect(
          find.descendant(
            of: find.byType(AppBottomNavigation),
            matching: find.text(label),
          ),
          findsOneWidget,
        );
      }
      await t.ensureVisible(find.text('Đăng xuất'));
      await t.pumpAndSettle();
      expect(find.byIcon(Icons.logout_rounded), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
  for (final scale in [1.0, 1.6]) {
    testWidgets('shift detail separates closure and notes at scale $scale', (
      t,
    ) async {
      t.view.physicalSize = const Size(360, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final shift = StaffShift(
        id: 'detail',
        buildingId: 'b',
        staffId: 'me',
        type: 'NIGHT',
        start: DateTime(2026, 10, 20, 22),
        end: DateTime(2026, 10, 21, 6),
        status: 'COMPLETED',
        notes:
            'Kiểm tra hành lang\n[Tự kết thúc lúc 06:31 21/10/2026: quá giờ kết thúc 30 phút]',
      );
      final source = fixtures.FakeStaff()..data = [shift];
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: StaffShiftDetailPage(
            shift: shift,
            buildingName: 'Tòa nhà A',
            source: source,
            accountId: 'me',
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Tòa nhà A'), findsNothing);
      expect(find.text('Hệ thống đã đóng ca'), findsOneWidget);
      expect(find.text('Kiểm tra hành lang'), findsOneWidget);
      expect(find.textContaining('[Tự kết thúc'), findsNothing);
      expect(find.text('22:00'), findsOneWidget);
      expect(find.text('06:00'), findsOneWidget);
      expect(find.text('21/10/2026'), findsOneWidget);
      expect(find.byIcon(Icons.nightlight_round), findsOneWidget);
      expect(find.text('Bắt đầu ca'), findsNothing);
      expect(find.text('Kết thúc ca'), findsNothing);
      await t.ensureVisible(find.text('Gửi cho ca sau'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }
  for (final type in ['MORNING', 'AFTERNOON', 'NIGHT']) {
    for (final status in ['SCHEDULED', 'IN_PROGRESS', 'COMPLETED', 'NO_SHOW']) {
      testWidgets('schedule icon stays consistent for $type / $status', (
        t,
      ) async {
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: StaffScheduleCard(
                shift: StaffShift(
                  id: 'icon-test',
                  buildingId: 'building',
                  staffId: 'staff',
                  type: type,
                  start: DateTime(2026, 10, 21, 14),
                  end: DateTime(2026, 10, 21, 22),
                  status: status,
                ),
                onTap: () {},
              ),
            ),
          ),
        );
        final expected = switch (type) {
          'AFTERNOON' => Icons.wb_twilight,
          'NIGHT' => Icons.nightlight_round,
          _ => Icons.wb_sunny_outlined,
        };
        expect(find.byIcon(expected), findsOneWidget);
        final icon = t.widget<Icon>(find.byIcon(expected));
        expect(
          icon.color,
          type == 'AFTERNOON'
              ? const Color(0xFFFFA23A)
              : const Color(0xFF1664FF),
        );
        if (type == 'AFTERNOON') {
          expect(
            t.widget<Icon>(find.byIcon(expected)).color,
            const Color(0xFFFFA23A),
          );
          expect(find.text('Ca chiều'), findsOneWidget);
        }
        expect(t.takeException(), isNull);
      });
    }
  }
  for (final scale in [1.0, 1.6]) {
    testWidgets(
      'shift redesign keeps four tabs aligned and prioritizes actionable shifts $scale',
      (t) async {
        t.view.physicalSize = const Size(360, 800);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final source = fixtures.FakeStaff()
          ..data = [
            fixtures.shift('closed', status: 'COMPLETED'),
            fixtures.shift('next'),
          ];
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: StaffHomePage(source: source, clock: () => fixtures.today),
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
        final centers = [
          for (final label in ['Hôm nay', 'Sắp tới', 'Đã xong', 'Tất cả'])
            t.getCenter(find.widgetWithText(InkWell, label)).dy,
        ];
        expect(centers.every((y) => (y - centers.first).abs() < 1), true);
        expect(
          t
              .widgetList<StaffScheduleCard>(find.byType(StaffScheduleCard))
              .first
              .shift
              .id,
          'next',
        );
        expect(source.starts, 0);
        await t.tap(find.text('Đã xong'));
        await t.pumpAndSettle();
        expect(find.text('1 ca trực'), findsOneWidget);
        expect(
          t.widget<StaffScheduleCard>(find.byType(StaffScheduleCard)).shift.id,
          'closed',
        );
        expect(t.takeException(), isNull);
      },
    );
  }

  test('system closure is distinct from a staff-completed shift', () {
    final s = StaffShift(
      id: 'closed',
      buildingId: 'b',
      staffId: 'me',
      type: 'MORNING',
      start: fixtures.today,
      end: fixtures.today.add(const Duration(hours: 8)),
      status: 'COMPLETED',
      notes:
          'Kiểm tra hành lang\n[Tự kết thúc lúc 14:31: quá giờ kết thúc 30 phút mà chưa bấm kết thúc ca hoặc bàn giao]',
    );
    expect(s.statusLabel, 'Hệ thống đóng');
    expect(s.displayNotes, 'Kiểm tra hành lang');
    expect(
      fixtures.shift('normal', status: 'COMPLETED').statusLabel,
      'Đã hoàn thành',
    );
  });

  for (final scale in [1.0, 1.6]) {
    testWidgets(
      'overview keeps readable rows and working shift/history navigation at scale $scale',
      (t) async {
        t.view.physicalSize = const Size(360, 800);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final source = fixtures.FakeStaff()
          ..data = [fixtures.shift('closed', status: 'COMPLETED')];
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: StaffHomePage(source: source, clock: () => fixtures.today),
          ),
        );
        await t.pumpAndSettle();
        expect(find.text('Bản đồ tòa nhà'), findsNothing);
        await t.ensureVisible(find.text('Xem tất cả'));
        await t.tap(find.text('Xem tất cả'));
        await t.pumpAndSettle();
        expect(
          find.text('Lịch làm việc và trạng thái ca của bạn'),
          findsOneWidget,
        );
        await t.tap(
          find.descendant(
            of: find.byType(AppBottomNavigation),
            matching: find.text('Tổng quan'),
          ),
        );
        await t.pumpAndSettle();
        await t.scrollUntilVisible(find.text('Xem lịch sử'), 160);
        await t.tap(find.text('Xem lịch sử'));
        await t.pumpAndSettle();
        expect(find.text('Biên bản theo ca'), findsOneWidget);
        expect(t.takeException(), isNull);
      },
    );
  }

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
      expect(find.widgetWithText(TextButton, 'Tạo bàn giao'), findsNothing);
      expect(find.text('Tạo bàn giao khi đang trong ca trực.'), findsOneWidget);
      expect(find.text('Xem lịch sử'), findsOneWidget);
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
