import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/route_panels.dart';
import 'support/fake_route_source.dart';

void main() {
  testWidgets(
    'descending confirmation follows floor order and does not arrive early',
    (t) async {
      final base = twoFloorRoute();
      final route = RouteResult(
        from: 'Upper',
        to: 'Lower',
        arrival: base.arrival,
        distanceM: base.distanceM,
        durationS: base.durationS,
        legs: base.legs,
        transitions: base.transitions,
        steps: const [
          RouteStep(
            kind: RouteStepKind.walk,
            text: 'Walk to lift',
            floorId: 'f1',
          ),
          RouteStep(
            kind: RouteStepKind.vertical,
            text: 'Take lift down',
            floorId: 'f1',
            rideType: 'elevator',
          ),
          RouteStep(kind: RouteStepKind.walk, text: 'Continue', floorId: 'f2'),
          RouteStep(
            kind: RouteStepKind.arrive,
            text: 'Destination',
            floorId: 'f2',
          ),
        ],
      );
      final controller = RouteController(
        buildingId: 'b',
        destination: const RouteDestination(poiId: 'p', name: 'Lower'),
        dataSource: FakeRouteSource(result: route),
      )..setStart(const StartPoint(endpoint: PoiEndpoint('s'), title: 'Upper'));
      addTearDown(controller.dispose);
      await controller.findRoute();
      controller.begin();
      controller.next();
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: ListenableBuilder(
                listenable: controller,
                builder: (_, _) => RouteGuidancePanel(
                  controller: controller,
                  floorTitle: 'Upper',
                  floorOrders: const {'f1': 3, 'f2': 1},
                  onClose: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Đã xuống tầng'), findsOneWidget);
      expect(find.text('Đã lên tầng'), findsNothing);
      await t.tap(find.byKey(const ValueKey('route-next-step')));
      await t.pumpAndSettle();
      expect(controller.phase, RoutePhase.guidance);
      expect(controller.stepIndex, 2);
      await t.tap(find.byKey(const ValueKey('route-next-step')));
      await t.pumpAndSettle();
      expect(find.text('Đã đến nơi'), findsOneWidget);
      expect(controller.phase, RoutePhase.guidance);
      await t.tap(find.byKey(const ValueKey('route-next-step')));
      expect(controller.phase, RoutePhase.arrived);
    },
  );

  for (final scale in [1.0, 2.0]) {
    testWidgets('guidance actions remain reachable at 320pt, scale $scale', (
      t,
    ) async {
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final controller = RouteController(
        buildingId: 'b',
        destination: const RouteDestination(poiId: 'p', name: 'Haidilao'),
        dataSource: FakeRouteSource(),
      );
      addTearDown(controller.dispose);
      controller.setStart(
        const StartPoint(endpoint: PoiEndpoint('s'), title: 'Sephora'),
      );
      await controller.findRoute();
      controller.begin();
      var closed = false;
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: ListenableBuilder(
                listenable: controller,
                builder: (_, _) => RouteGuidancePanel(
                  controller: controller,
                  floorTitle: 'Ground Floor',
                  floorOrders: const {'f1': 1, 'f2': 2},
                  onClose: () => closed = true,
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('MỐC 1/4'), findsOneWidget);
      final handle = find.byKey(const ValueKey('guidance-sheet-handle'));
      await t.ensureVisible(handle);
      await t.drag(handle, const Offset(0, 90));
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('route-guidance-progress')),
        findsNothing,
      );
      expect(controller.stepIndex, 0);
      await t.drag(handle, const Offset(0, -90));
      await t.pumpAndSettle();
      expect(
        t
            .widget<Semantics>(
              find.byKey(const ValueKey('route-guidance-progress')),
            )
            .properties
            .value,
        '1/4',
      );
      await t.ensureVisible(find.byKey(const ValueKey('route-next-step')));
      await t.tap(find.byKey(const ValueKey('route-next-step')));
      await t.pumpAndSettle();
      expect(controller.stepIndex, 1);
      expect(
        t
            .widget<Semantics>(
              find.byKey(const ValueKey('route-guidance-progress')),
            )
            .properties
            .value,
        '2/4',
      );
      expect(find.text('Đã lên tầng'), findsOneWidget);
      await t.ensureVisible(find.text('Quay lại'));
      await t.tap(find.text('Quay lại'));
      await t.pumpAndSettle();
      expect(controller.stepIndex, 0);
      await t.ensureVisible(find.text('MỐC 1/4'));
      await t.tap(find.text('MỐC 1/4'));
      await t.pumpAndSettle();
      expect(find.text('Các chặng'), findsOneWidget);
      await t.scrollUntilVisible(
        find.text('Mốc 3'),
        80,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );
      await t.ensureVisible(find.text('Mốc 3'));
      await t.pumpAndSettle();
      await t.tap(find.text('Mốc 3').hitTestable());
      await t.pumpAndSettle();
      expect(controller.stepIndex, 2);
      await t.ensureVisible(find.byTooltip('Dừng chỉ đường'));
      await t.tap(find.byTooltip('Dừng chỉ đường'));
      expect(closed, isTrue);
      expect(t.takeException(), isNull);
    });
  }
}
