import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
import 'package:wayflo_mobile/features/navigation/presentation/pages/route_setup_page.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/route_calculation_panel.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/route_panels.dart';
import 'building_3d_page_test.dart' show building;
import 'support/fake_map_source.dart';
import 'support/fake_route_source.dart';
import 'support/indoor_directory_action.dart';

class DelayedRoutes extends FakeRouteSource {
  Completer<RouteResult>? pending;
  @override
  Future<RouteResult> findRoute(
    String buildingId, {
    required RouteEndpoint from,
    required RouteEndpoint to,
    RouteMode mode = RouteMode.fastest,
  }) async {
    if (pending != null) return pending!.future;
    return super.findRoute(buildingId, from: from, to: to, mode: mode);
  }
}

void main() {
  for (final scenario in [
    'success',
    'failure',
    'cancel',
    'setup-back-button',
    'setup-back-system',
  ]) {
    final fail = scenario == 'failure';
    testWidgets(
      'setup closes before route calculation completes scenario=$scenario',
      (t) async {
        t.view.physicalSize = const Size(393, 852);
        t.view.devicePixelRatio = 1;
        t.view.padding = const FakeViewPadding(top: 59, bottom: 34);
        t.view.viewPadding = t.view.padding;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        addTearDown(t.view.resetPadding);
        addTearDown(t.view.resetViewPadding);
        final routes = DelayedRoutes();
        await t.pumpWidget(
          RepaintBoundary(
            key: const ValueKey('calculation-preview'),
            child: MaterialApp(
              home: Building3DPage(
                building: building,
                dataSource: FakeMapSource(),
                routeDataSource: routes,
                preparedRoute: const PreparedRoute(
                  destination: RouteDestination(
                    poiId: 'Haidilao',
                    name: 'Haidilao',
                  ),
                  start: StartPoint(
                    endpoint: PoiEndpoint('Zara'),
                    title: 'Zara',
                  ),
                ),
                mapBuilder: (_, _, _) => const ColoredBox(
                  color: Colors.white,
                  child: Center(child: Text('test-map')),
                ),
              ),
            ),
          ),
        );
        await pumpIndoorTransition(t);
        await pumpIndoorTransition(t);
        expect(find.byType(RouteOverviewPanel), findsOneWidget);
        await t.tap(find.byTooltip('Thiết lập lộ trình'));
        await pumpIndoorTransition(t);
        expect(find.byType(RouteSetupPage), findsOneWidget);
        final setup = t.widget<RouteSetupPage>(find.byType(RouteSetupPage));
        expect(setup.controller.start?.title, 'Zara');
        expect(setup.controller.destination.name, 'Haidilao');
        expect(setup.controller.mode, RouteMode.fastest);
        if (scenario.startsWith('setup-back-')) {
          if (scenario == 'setup-back-button') {
            await t.tap(find.byTooltip('Quay lại'));
          } else {
            await t.binding.handlePopRoute();
          }
          await pumpIndoorTransition(t);
          expect(find.byType(RouteSetupPage), findsNothing);
          expect(find.byType(RouteOverviewPanel), findsNothing);
          expect(find.byType(RouteCalculationPanel), findsNothing);
          expect(find.byType(Building3DPage), findsOneWidget);
          expect(find.text('test-map'), findsOneWidget);
          expect(
            find.byKey(const ValueKey('map-display-control')),
            findsOneWidget,
          );
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox.shrink());
          return;
        }
        routes.pending = Completer<RouteResult>();
        await t.tap(find.text('Xem lộ trình'));
        await pumpIndoorTransition(t);
        expect(find.byType(RouteSetupPage), findsNothing);
        expect(find.byType(RouteCalculationPanel), findsOneWidget);
        final panel = find.byType(RouteCalculationPanel);
        expect(t.getRect(panel).bottom, 852);
        expect(find.byType(WayFloLoading), findsWidgets);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.text('test-map'), findsOneWidget);
        if (scenario == 'success') {
          final boundary = t.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('calculation-preview')),
          );
          await t.runAsync(() async {
            final capture = await boundary.toImage(pixelRatio: 2);
            final bytes = await capture.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await File(
              'build/route-calculation-loading.png',
            ).writeAsBytes(bytes!.buffer.asUint8List());
            capture.dispose();
          });
        }
        if (scenario == 'cancel') {
          await t.tap(find.byTooltip('Đóng lộ trình'));
          await pumpIndoorTransition(t);
          expect(find.byType(RouteCalculationPanel), findsNothing);
          routes.pending!.complete(twoFloorRoute());
          await pumpIndoorTransition(t);
          expect(find.byType(RouteOverviewPanel), findsNothing);
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox.shrink());
          return;
        }

        if (fail) {
          routes.pending!.completeError(const ServerException('Mất kết nối'));
          await pumpIndoorTransition(t);
          expect(find.text('Mất kết nối'), findsOneWidget);
          expect(find.text('Thử lại'), findsOneWidget);
          expect(t.getRect(panel).bottom, 852);
          expect(t.getRect(find.text('Sửa lộ trình')).bottom, lessThan(818));
          routes.pending = Completer<RouteResult>();
          await t.tap(find.text('Thử lại'));
          await pumpIndoorTransition(t);
          expect(find.byType(WayFloLoading), findsWidgets);
        }
        routes.pending!.complete(twoFloorRoute());
        await pumpIndoorTransition(t);
        expect(find.byType(RouteCalculationPanel), findsNothing);
        expect(find.byType(RouteOverviewPanel), findsOneWidget);
        if (scenario == 'success') {
          final display = find.byKey(const ValueKey('map-display-control'));
          final overviewPosition = t.getTopRight(display);
          Size? overviewMenu;
          for (final guidance in [false, true]) {
            if (guidance) {
              final start = find.text('Bắt đầu');
              await t.ensureVisible(start);
              await t.tap(start);
              await pumpIndoorTransition(t);
              expect(find.byType(RouteGuidancePanel), findsOneWidget);
            }
            expect(t.getTopRight(display), overviewPosition);
            await t.tap(display);
            await pumpIndoorTransition(t);
            final menu = t.getSize(
              find.byKey(const ValueKey('map-display-popover')),
            );
            expect(menu.width, 120);
            final first = t.getTopLeft(
              find.byKey(const ValueKey('display-floor-f1')),
            );
            final second = t.getTopLeft(
              find.byKey(const ValueKey('display-floor-f2')),
            );
            expect(second.dy, greaterThan(first.dy));
            expect(second.dx, first.dx);
            if (guidance) {
              expect(menu, overviewMenu);
            } else {
              overviewMenu = menu;
            }
            await t.tap(find.byKey(const ValueKey('display-floor-f2')));
            await pumpIndoorTransition(t);
            expect(
              find.byKey(const ValueKey('map-display-popover')),
              findsNothing,
            );
            await t.tap(display);
            await pumpIndoorTransition(t);
            await t.tap(find.text('Tất cả'));
            await pumpIndoorTransition(t);
            expect(
              find.byKey(const ValueKey('map-display-popover')),
              findsNothing,
            );
          }
        }
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
