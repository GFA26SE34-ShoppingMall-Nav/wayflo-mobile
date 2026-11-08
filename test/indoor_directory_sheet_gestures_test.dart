import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';

import 'building_3d_page_test.dart' show building;
import 'support/fake_map_source.dart';
import 'support/fake_search_source.dart';
import 'support/indoor_directory_action.dart';

void main() {
  testWidgets('directory snaps between half and full over the map header', (
    tester,
  ) async {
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
    final mapSearch = find.text('Tìm gian hàng, tiện ích…');
    expect(tester.getTopLeft(panel).dy, closeTo(412, 1));
    expect(mapSearch.hitTestable(), findsOneWidget);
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
