import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/route_panels.dart';
import 'support/fake_route_source.dart';

void main() {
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
                  onClose: () => closed = true,
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Bước 1/4 · Tầng G'), findsOneWidget);
      await t.ensureVisible(find.byKey(const ValueKey('route-next-step')));
      await t.tap(find.byKey(const ValueKey('route-next-step')));
      await t.pumpAndSettle();
      expect(controller.stepIndex, 1);
      expect(find.text('Đã lên tầng'), findsOneWidget);
      await t.ensureVisible(find.text('Trước'));
      await t.tap(find.text('Trước'));
      await t.pumpAndSettle();
      expect(controller.stepIndex, 0);
      await t.ensureVisible(find.text('Xem chặng'));
      await t.tap(find.text('Xem chặng'));
      await t.pumpAndSettle();
      expect(find.text('Các chặng'), findsOneWidget);
      await t.tap(find.byTooltip('Đóng'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byTooltip('Dừng chỉ đường'));
      await t.tap(find.byTooltip('Dừng chỉ đường'));
      expect(closed, isTrue);
      expect(t.takeException(), isNull);
    });
  }
}
