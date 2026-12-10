import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/route_notice.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/route_panels.dart';
import 'support/fake_route_source.dart';

void main() {
  testWidgets(
    'expanded route modes fit one row and the selected button is blue',
    (tester) async {
      tester.view.physicalSize = const Size(520, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final source = FakeRouteSource();
      final controller = RouteController(
        buildingId: 'b',
        destination: const RouteDestination(poiId: 'p', name: 'Haidilao'),
        dataSource: source,
      )..setStart(const StartPoint(endpoint: PoiEndpoint('z'), title: 'Zara'));
      addTearDown(controller.dispose);
      await controller.findRoute();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: ListenableBuilder(
              listenable: controller,
              builder: (context, child) => RouteOverviewPanel(
                controller: controller,
                route: controller.result!,
                initiallyExpanded: true,
                onStart: () {},
                onChange: () {},
                onClose: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final buttons = [
        for (final mode in RouteMode.values)
          find.widgetWithText(OutlinedButton, mode.label),
      ];
      final height = tester.getTopLeft(buttons.first).dy;
      for (final button in buttons) {
        expect(button.hitTestable(), findsOneWidget);
        expect(tester.getTopLeft(button).dy, height);
      }
      Future<Color> paintedFill(Finder button) async {
        final surface = find
            .ancestor(of: button, matching: find.byType(RepaintBoundary))
            .first;
        final boundary = tester.renderObject<RenderRepaintBoundary>(surface);
        final sample =
            tester.getTopLeft(button) -
            tester.getTopLeft(surface) +
            const Offset(10, 22);
        return (await tester.runAsync(() async {
          final image = await boundary.toImage();
          try {
            final bytes = (await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!;
            final index =
                (sample.dy.round() * image.width + sample.dx.round()) * 4;
            return Color.fromARGB(
              bytes.getUint8(index + 3),
              bytes.getUint8(index),
              bytes.getUint8(index + 1),
              bytes.getUint8(index + 2),
            );
          } finally {
            image.dispose();
          }
        }))!;
      }

      expect(await paintedFill(buttons.first), WayFloTokens.brandBlue);

      await tester.tap(buttons.last);
      await tester.pumpAndSettle();
      expect(source.asked.last.mode, RouteMode.elevator);
      expect(await paintedFill(buttons.first), WayFloTokens.bgPrimary);
      expect(await paintedFill(buttons.last), WayFloTokens.brandBlue);
      expect(
        tester
            .widget<OutlinedButton>(buttons.last)
            .style
            ?.foregroundColor
            ?.resolve({}),
        WayFloTokens.bgPrimary,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('the route notice shows the full reopening date at phone width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RouteNoticeBanner(
            notices: [
              RouteNotice(
                blockId: 'block-1',
                targetType: 'ZONE',
                label: 'Vùng Tầng 1',
                reasonCode: 'MAINTENANCE',
                endTime: DateTime(2026, 12, 10, 23),
                detourExtraM: 20,
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Vùng Tầng 1 đang bảo trì'), findsOneWidget);
    expect(find.text('Mở lại dự kiến 23:00 · 10/12/2026'), findsOneWidget);
    expect(find.text('Đi vòng thêm 20 m', findRichText: true), findsOneWidget);
    await tester.tap(find.byType(RouteNoticeBanner));
    await tester.pumpAndSettle();
    expect(find.text('Cập nhật lộ trình'), findsOneWidget);
    expect(find.textContaining('23:00 ngày 10/12/2026'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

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
