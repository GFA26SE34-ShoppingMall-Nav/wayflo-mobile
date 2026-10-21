import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/presentation/controllers/building_3d_controller.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_home_page.dart';
import 'staff_ui_test.dart' show FakeStaff, today;
import 'support/fake_map_source.dart';
import 'support/fake_route_source.dart';

void main() {
  testWidgets(
    'Staff shares 2D/3D route renderer and keeps route when switching tabs',
    (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final routes = FakeRouteSource();
      Building3DController? map;
      var builds = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: StaffHomePage(
            source: FakeStaff(),
            clock: () => today,
            mapBuilder: (building) {
              builds++;
              return Building3DPage(
                building: building,
                enableStaffTools: true,
                dataSource: FakeMapSource(),
                routeDataSource: routes,
                defaultRouteMode: RouteMode.fastest,
                mapBuilder: (_, c, _) {
                  map = c;
                  return const ColoredBox(color: Colors.white);
                },
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tòa nhà A').last);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Building3DPage>(find.byType(Building3DPage))
            .enableStaffTools,
        isTrue,
      );
      await tester.scrollUntilVisible(
        find.text('Haidilao'),
        80,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Haidilao'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chỉ đường'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chọn địa điểm trong tòa nhà'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zara'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xem lộ trình'));
      await tester.pumpAndSettle();
      final result = map!.route;
      expect(result, isNotNull);
      expect(map!.selectedFloorId, isNull);
      for (final key in ['route-view-2d', 'route-view-3d']) {
        final size = tester.getSize(find.byKey(ValueKey(key)));
        expect(size.width, greaterThanOrEqualTo(44));
        expect(size.height, greaterThanOrEqualTo(44));
      }
      await tester.tap(find.byKey(const ValueKey('route-view-2d')));
      await tester.pumpAndSettle();
      expect(map!.view2D, isTrue);
      await tester.tap(find.text('Tôi').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tòa nhà A').last);
      await tester.pumpAndSettle();
      expect(map!.route, same(result));
      expect(map!.view2D, isTrue);
      await tester.tap(find.byKey(const ValueKey('route-view-3d')));
      await tester.pumpAndSettle();
      expect(map!.selectedFloorId, isNull);
      expect(map!.view2D, isFalse);
      expect(builds, 1);
      expect(routes.asked, hasLength(1));
      expect(tester.takeException(), isNull);
    },
  );
}
