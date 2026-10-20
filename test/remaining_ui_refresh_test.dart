import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/core/widgets/flow_ui.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_poi_list_page.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_shift_pages.dart';
import 'building_poi_ui_test.dart' as pois;
import 'staff_ui_test.dart' as staff;

void main() {
  testWidgets('modern geometry is opt-in and preserves default map scopes', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: DashVisitorScaffold(
          body: Builder(
            builder: (context) {
              expect(RemainingUiTheme.active(context), isFalse);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    await t.pumpWidget(
      MaterialApp(
        home: DashVisitorScaffold(
          modern: true,
          background: 'app-soft-blue-portrait.png',
          body: Builder(
            builder: (context) {
              expect(RemainingUiTheme.active(context), isTrue);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    expect(find.byType(RemainingUiBackdrop), findsOneWidget);
    // Modern screens intentionally reuse the same full-screen Splash artwork.
    expect(find.byType(Image), findsOneWidget);
  });

  for (final large in [false, true]) {
    for (final isStaff in [false, true]) {
      testWidgets('catalog compact rows staff=$isStaff large=$large', (
        t,
      ) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = large
            ? const Size(320, 640)
            : const Size(393, 820);
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final source = pois.FakePois();
        await t.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(large ? 2 : 1)),
              child: child!,
            ),
            home: BuildingPoiListPage(
              building: staff.testBuilding,
              source: source,
              staff: isStaff,
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(find.text('Cửa hàng & tiện ích'), findsOneWidget);
        expect(find.byType(FlowPoiRow), findsOneWidget);
        expect(
          find.byTooltip('Lọc theo trạng thái'),
          isStaff ? findsOneWidget : findsNothing,
        );
        expect(find.text('Chưa có ảnh'), findsNothing);
        expect(t.takeException(), isNull);
      });
    }
  }

  testWidgets('active shift actions stay reachable outside scrolling notes', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(393, 820);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final source = staff.FakeStaff()
      ..data = [staff.shift('active', status: 'IN_PROGRESS')];
    await t.pumpWidget(
      MaterialApp(
        home: StaffShiftDetailPage(
          shift: source.data.first,
          buildingName: staff.testBuilding.name,
          source: source,
          accountId: 'me',
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byType(FlowActionBar), findsOneWidget);
    expect(find.text('Tạo bàn giao cho ca sau').hitTestable(), findsOneWidget);
    expect(find.text('Kết thúc ca').hitTestable(), findsOneWidget);
    expect(source.starts, 0);
    expect(source.completes, 0);
    expect(t.takeException(), isNull);
  });
}
