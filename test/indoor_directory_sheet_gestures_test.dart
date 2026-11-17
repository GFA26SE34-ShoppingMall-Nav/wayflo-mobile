import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';

import 'building_3d_page_test.dart' show building;
import 'support/fake_map_source.dart';
import 'support/fake_search_source.dart';
import 'support/indoor_directory_action.dart';

void main() {
  for (final useTitle in [false, true]) {
    testWidgets(
      'short downward swipe collapses without refresh title=$useTitle',
      (tester) async {
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1;
        tester.view.padding = const FakeViewPadding(top: 24);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPadding);
        await tester.pumpWidget(
          MaterialApp(
            home: Building3DPage(
              building: building,
              dataSource: FakeMapSource(),
              searchSource: FakeSearchSource(),
              mapBuilder: (_, _, _) => const SizedBox.expand(),
            ),
          ),
        );
        await pumpIndoorTransition(tester);
        await openIndoorDirectory(tester);
        final panel = find.byKey(const ValueKey('building-3d-explore-sheet'));
        final handle = find.byTooltip('Đổi chiều cao danh sách');
        await tester.tap(handle);
        await pumpIndoorTransition(tester);
        expect(tester.getTopLeft(panel).dy, closeTo(24, 1));
        final target = useTitle ? find.text('Địa điểm') : handle;
        // Less than half the sheet travel, with low velocity: used to snap back.
        await tester.timedDrag(
          target,
          const Offset(0, 85),
          const Duration(seconds: 1),
        );
        await pumpIndoorTransition(tester);
        expect(tester.getTopLeft(panel).dy, closeTo(412, 1));
        expect(find.bySemanticsLabel('Đang làm mới'), findsNothing);
        await tester.timedDrag(
          handle,
          const Offset(0, 85),
          const Duration(seconds: 1),
        );
        await pumpIndoorTransition(tester);
        expect(panel, findsNothing);
        expect(
          find.byKey(const ValueKey('indoor-directory-open')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets('directory snaps between half and full over the map header', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 24);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    var mapBuilds = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Building3DPage(
          building: building,
          dataSource: FakeMapSource(),
          searchSource: FakeSearchSource(),
          mapBuilder: (_, _, _) {
            mapBuilds++;
            return const SizedBox.expand();
          },
        ),
      ),
    );
    await pumpIndoorTransition(tester);
    await openIndoorDirectory(tester);
    final panel = find.byKey(const ValueKey('building-3d-explore-sheet'));
    final handle = find.byTooltip('Đổi chiều cao danh sách');
    final mapSearch = find.text('Tìm gian hàng, tiện ích…');
    expect(tester.getTopLeft(panel).dy, closeTo(412, 1));
    expect(mapSearch.hitTestable(), findsOneWidget);
    mapBuilds = 0;
    final gesture = await tester.startGesture(tester.getCenter(handle));
    for (var frame = 0; frame < 24; frame++) {
      await gesture.moveBy(const Offset(0, -6));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(
      mapBuilds,
      0,
      reason: 'Dragging the directory must not rebuild the map',
    );
    await gesture.up();
    await pumpIndoorTransition(tester);
    // Reset to half before checking both snap destinations.
    await tester.tap(handle);
    await pumpIndoorTransition(tester);
    if (tester.getTopLeft(panel).dy < 400) {
      await tester.tap(handle);
      await pumpIndoorTransition(tester);
    }
    await tester.timedDrag(
      handle,
      const Offset(0, -340),
      const Duration(seconds: 1),
    );
    await pumpIndoorTransition(tester);
    expect(tester.getTopLeft(panel).dy, closeTo(24, 1));
    expect(mapSearch.hitTestable(), findsNothing);
    await tester.timedDrag(
      handle,
      const Offset(0, 340),
      const Duration(seconds: 1),
    );
    await pumpIndoorTransition(tester);
    expect(tester.getTopLeft(panel).dy, closeTo(412, 1));
    expect(mapSearch.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
