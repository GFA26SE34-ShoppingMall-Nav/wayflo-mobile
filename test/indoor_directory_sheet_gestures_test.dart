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
    final compact = find.byKey(const ValueKey('indoor-directory-open'));
    final compactTop = tester.getTopLeft(compact).dy;
    final openGesture = await tester.startGesture(tester.getCenter(compact));
    await openGesture.moveBy(const Offset(0, -30));
    await openGesture.moveBy(const Offset(0, -64));
    await tester.pump();
    expect(tester.getTopLeft(compact).dy, lessThan(compactTop - 40));
    await openGesture.up();
    await pumpIndoorTransition(tester);
    final panel = find.byKey(const ValueKey('building-3d-explore-sheet'));
    final handle = find.byTooltip('Đổi chiều cao danh sách');
    final mapControl = find.byKey(const ValueKey('map-display-control'));
    expect(tester.getTopLeft(panel).dy, closeTo(412, 1));
    expect(mapControl.hitTestable(), findsOneWidget);
    mapBuilds = 0;
    final gesture = await tester.startGesture(tester.getCenter(handle));
    await gesture.moveBy(const Offset(0, -30));
    await gesture.moveBy(const Offset(0, -12));
    await tester.pump(const Duration(milliseconds: 16));
    final draggingSize = tester.getSize(panel);
    final draggingTop = tester.getTopLeft(panel).dy;
    for (var frame = 0; frame < 18; frame++) {
      await gesture.moveBy(const Offset(0, -6));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(tester.getSize(panel), draggingSize);
    expect(tester.getTopLeft(panel).dy, lessThan(draggingTop));
    expect(
      mapBuilds,
      0,
      reason: 'Dragging the directory must not rebuild the map',
    );
    final releasedTop = tester.getTopLeft(panel).dy;
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.getTopLeft(panel).dy, inExclusiveRange(24, releasedTop));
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
    expect(mapControl.hitTestable(), findsNothing);
    await tester.timedDrag(
      handle,
      const Offset(0, 340),
      const Duration(seconds: 1),
    );
    await pumpIndoorTransition(tester);
    expect(tester.getTopLeft(panel).dy, closeTo(412, 1));
    expect(mapControl.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
