import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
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
        var overviews = 0;
        String? selectedFloor;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  const Expanded(child: ColoredBox(color: Colors.white)),
                  RouteOverviewPanel(
                    controller: idleRouteController(),
                    route: twoFloorRoute(),
                    floorTitles: const {'f1': 'Tầng 1', 'f2': 'Tầng 2'},
                    shownFloorId: null,
                    onFloor: (id) => selectedFloor = id,
                    onStart: () => starts++,
                    onChange: () {},
                    onClose: () => closes++,
                    onOverview: () => overviews++,
                  ),
                ],
              ),
            ),
          ),
        );
        final sheet = find.byKey(const ValueKey('route-sheet-gesture'));
        final compactHeight = tester.getSize(sheet).height;
        expect(find.text('Thay đổi'), findsNothing);
        await tester.tap(find.text('Tầng 2'));
        expect(selectedFloor, 'f2');
        await tester.drag(sheet, const Offset(0, -100));
        await tester.pumpAndSettle();
        expect(find.text('Thay đổi'), findsOneWidget);
        expect(find.text('Xuất phát từ Zara'), findsOneWidget);
        expect(find.text('Dùng thang máy lên Tầng 2'), findsOneWidget);
        expect(find.text('Đến Haidilao'), findsOneWidget);
        expect(tester.getSize(sheet).height, greaterThan(compactHeight));
        // Drag the sheet handle, not the scrolling list of directions.
        await tester.dragFrom(
          tester.getTopLeft(sheet) + const Offset(140, 10),
          const Offset(0, 100),
        );
        await tester.pumpAndSettle();
        expect(tester.getSize(sheet).height, compactHeight);
        expect(find.text('Thay đổi'), findsNothing);
        expect(closes, 0);
        await tester.dragFrom(
          tester.getTopLeft(sheet) + const Offset(140, 10),
          const Offset(0, 100),
        );
        await tester.pumpAndSettle();
        expect(tester.getSize(sheet).height, lessThan(compactHeight));
        expect(find.text('Xem lộ trình'), findsOneWidget);
        await tester.tap(find.text('Xem lộ trình'));
        await tester.pumpAndSettle();
        expect(overviews, 1);
        await tester.tap(find.text('Bắt đầu'));
        expect(starts, 1);
        await tester.tap(find.byKey(const ValueKey('route-sheet-expand')));
        await tester.pumpAndSettle();
        expect(find.text('Thay đổi'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'the overview greys out a mode with no route and switches on a tap',
    (tester) async {
      final source = FakeRouteSource(
        result: twoFloorRoute(
          availableModes: {RouteMode.fastest, RouteMode.avoidStairs},
        ),
      );
      final controller = RouteController(
        buildingId: 'b',
        destination: const RouteDestination(poiId: 'p', name: 'Haidilao'),
        dataSource: source,
      )..setStart(const StartPoint(endpoint: PoiEndpoint('z'), title: 'Zara'));
      addTearDown(controller.dispose);
      await controller.findRoute();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                const Expanded(child: ColoredBox(color: Colors.white)),
                ListenableBuilder(
                  listenable: controller,
                  builder: (_, _) => RouteOverviewPanel(
                    controller: controller,
                    route: controller.result!,
                    floorTitles: const {},
                    shownFloorId: null,
                    onFloor: (_) {},
                    onStart: () {},
                    onChange: () {},
                    onClose: () {},
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      final modeSelector = find.byKey(const ValueKey('route-mode-selector'));
      expect(find.textContaining('Không có đường'), findsNothing);
      await tester.tap(modeSelector);
      await tester.pumpAndSettle();
      expect(find.textContaining('Không có đường'), findsOneWidget);
      expect(
        tester
            .widget<TextButton>(
              find.byKey(const ValueKey('route-mode-ACCESSIBLE')),
            )
            .onPressed,
        isNull,
      );
      await tester.pumpAndSettle();
      expect(source.asked, hasLength(1));
      expect(find.text('Chi tiết lộ trình'), findsOneWidget);

      final avoidStairs = find.byKey(const ValueKey('route-mode-AVOID_STAIRS'));
      await tester.ensureVisible(avoidStairs);
      await tester.tap(avoidStairs);
      await tester.pumpAndSettle();
      expect(source.asked.last.mode, RouteMode.avoidStairs);
      expect(controller.mode, RouteMode.avoidStairs);
      expect(controller.phase, RoutePhase.overview);
      expect(find.text('Tránh thang bộ'), findsOneWidget);
      expect(find.textContaining('Không có đường'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
