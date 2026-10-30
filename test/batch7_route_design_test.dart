import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/route_panels.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'support/fake_route_source.dart';

void main() {
  setUpAll(() async {
    final font = FontLoader('Geist');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/Geist-$weight.ttf'));
    }
    await font.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final config in [
    (const Size(393, 852), 1.0),
    (const Size(320, 640), 2.0),
    (const Size(740, 360), 1.0),
  ]) {
    for (final state in ['overview', 'guidance', 'arrival']) {
      testWidgets('Batch7 $state fits ${config.$1} at ${config.$2}', (t) async {
        t.view.physicalSize = config.$1;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final c = RouteController(
          buildingId: 'b',
          destination: const RouteDestination(poiId: 'p', name: 'Starbucks'),
          dataSource: FakeRouteSource(),
        );
        addTearDown(c.dispose);
        c.setStart(const StartPoint(endpoint: PoiEndpoint('z'), title: 'Zara'));
        await c.findRoute();
        if (state == 'guidance') c.begin();
        final panel = switch (state) {
          'overview' => RouteOverviewPanel(
            route: c.result!,
            floorTitles: const {},
            shownFloorId: 'f1',
            onFloor: (_) {},
            onStart: () {},
            onChange: () {},
            onClose: () {},
          ),
          'guidance' => RouteGuidancePanel(
            controller: c,
            floorTitle: 'Tầng 1',
            showInstruction: false,
            onClose: () {},
            onRelocalize: () {},
          ),
          _ => RouteArrivalPanel(
            destination: 'Starbucks',
            endsBeside: false,
            onDone: () {},
            onReview: (_) {},
          ),
        };
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(config.$2)),
              child: child!,
            ),
            home: RepaintBoundary(
              key: const ValueKey('preview'),
              child: MapExperienceTheme(
                child: Scaffold(
                  body: Stack(
                    children: [
                      const Positioned.fill(
                        child: ColoredBox(color: Color(0xFFE5F3FF)),
                      ),
                      if (state == 'guidance')
                        Align(
                          alignment: Alignment.topCenter,
                          child: RouteInstructionBanner(controller: c),
                        ),
                      Align(alignment: Alignment.bottomCenter, child: panel),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        if (config.$1.width == 393) {
          final boundary = t.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('preview')),
          );
          await t.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 2);
            final data = await image.toByteData(format: ui.ImageByteFormat.png);
            await File(
              'build/batch7-$state.png',
            ).writeAsBytes(data!.buffer.asUint8List());
            image.dispose();
          });
        }
        if (state == 'guidance') {
          await t.ensureVisible(find.text('Xem chặng'));
          await t.tap(find.text('Xem chặng'));
          await t.pumpAndSettle();
          expect(find.text('Các chặng'), findsOneWidget);
          expect(t.takeException(), isNull);
        }
      });
    }
  }
}
