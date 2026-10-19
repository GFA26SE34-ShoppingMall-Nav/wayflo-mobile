import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/route_panels.dart';
import 'support/fake_route_source.dart';

void main() {
  for (final width in [320.0, 400.0]) {
    testWidgets(
      'route sheet collapses and expands at width $width without ending route',
      (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var starts = 0;
        var closes = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  const Expanded(child: ColoredBox(color: Colors.white)),
                  RouteOverviewPanel(
                    route: twoFloorRoute(),
                    floorTitles: const {},
                    shownFloorId: null,
                    onFloor: (_) {},
                    onStart: () => starts++,
                    onChange: () {},
                    onClose: () => closes++,
                  ),
                ],
              ),
            ),
          ),
        );
        final sheet = find.byKey(const ValueKey('route-sheet-gesture'));
        expect(tester.getSize(sheet).height, lessThan(200));
        expect(find.text('Thay đổi'), findsNothing);
        await tester.drag(sheet, const Offset(0, -100));
        await tester.pumpAndSettle();
        expect(find.text('Thay đổi'), findsOneWidget);
        expect(tester.getSize(sheet).height, greaterThan(200));
        // Drag the sheet handle, not the scrolling list of directions.
        await tester.dragFrom(
          tester.getTopLeft(sheet) + const Offset(140, 10),
          const Offset(0, 100),
        );
        await tester.pumpAndSettle();
        expect(tester.getSize(sheet).height, lessThan(200));
        expect(find.text('Thay đổi'), findsNothing);
        expect(closes, 0);
        await tester.tap(find.text('Bắt đầu'));
        expect(starts, 1);
        await tester.tap(find.byKey(const ValueKey('route-sheet-expand')));
        await tester.pumpAndSettle();
        expect(find.text('Thay đổi'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
