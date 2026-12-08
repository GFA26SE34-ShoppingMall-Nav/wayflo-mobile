import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/route_panels.dart';
import 'support/fake_route_source.dart';

void main() {
  for (final width in [320.0, 400.0]) {
    testWidgets(
      'route sheet expands and collapses after swipes at width $width without ending route',
      (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var starts = 0;
        var closes = 0;
        var overviews = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: Column(
                children: [
                  const Expanded(child: ColoredBox(color: Colors.white)),
                  RouteOverviewPanel(
                    controller: idleRouteController(),
                    route: twoFloorRoute(),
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
        expect(find.textContaining('Tầng 1 → Tầng 2'), findsNothing);
        await tester.drag(
          find.byKey(const ValueKey('route-sheet-drag-handle')),
          const Offset(0, -100),
        );
        await tester.pumpAndSettle();
        expect(tester.getSize(sheet).height, greaterThan(compactHeight));
        expect(find.text('Các tầng đi qua'), findsNothing);
        expect(find.text('Tầng 1'), findsNothing);
        expect(find.text('Tầng 2'), findsNothing);
        final transfer = find.text('Dùng thang máy lên Tầng 2');
        expect(transfer, findsOneWidget);
        final stepAfterTransfer = find.text('Đi 40 m tại Tầng 2');
        expect(stepAfterTransfer, findsOneWidget);
        expect(
          tester.getTopLeft(transfer).dy,
          lessThan(tester.getTopLeft(stepAfterTransfer).dy),
        );
        expect(find.text('Thay đổi'), findsNothing);
        await tester.drag(
          find.byKey(const ValueKey('route-sheet-drag-handle')),
          const Offset(0, 100),
        );
        await tester.pumpAndSettle();
        expect(tester.getSize(sheet).height, compactHeight);
        expect(find.text('Xem lộ trình'), findsNothing);
        expect(closes, 0);
        expect(overviews, 0);
        await tester.tap(find.text('Bắt đầu'));
        expect(starts, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('overview edits through setup without inline mode switching', (
    tester,
  ) async {
    final source = FakeRouteSource();
    final controller = RouteController(
      buildingId: 'b',
      destination: const RouteDestination(poiId: 'p', name: 'Haidilao'),
      dataSource: source,
    )..setStart(const StartPoint(endpoint: PoiEndpoint('z'), title: 'Zara'));
    addTearDown(controller.dispose);
    await controller.findRoute();
    var edits = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: RouteOverviewPanel(
              controller: controller,
              route: controller.result!,
              onStart: () {},
              onChange: () => edits++,
              onClose: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.my_location_outlined), findsOneWidget);
    expect(find.byIcon(Icons.place_outlined), findsOneWidget);
    expect(find.text('Xem lộ trình'), findsNothing);
    expect(find.text('Thu gọn'), findsNothing);
    expect(find.byKey(const ValueKey('route-mode-selector')), findsNothing);
    await tester.tap(find.byTooltip('Chỉnh sửa lộ trình'));
    expect(edits, 1);
    expect(source.asked, hasLength(1));
    expect(controller.phase, RoutePhase.overview);
    expect(tester.takeException(), isNull);
  });
}
