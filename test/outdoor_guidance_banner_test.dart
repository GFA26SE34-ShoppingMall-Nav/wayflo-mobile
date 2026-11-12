import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:wayflo_mobile/core/location/goong_directions_service.dart';
import 'package:wayflo_mobile/core/location/outdoor_guidance.dart';
import 'package:wayflo_mobile/core/widgets/map_flow_ui.dart';
import 'package:wayflo_mobile/core/widgets/outdoor_guidance_banner.dart';

OutdoorGuidance guidance() {
  final g = OutdoorGuidance(
    const RouteInfo(
      distanceText: '1 km',
      durationText: '5 phút',
      distanceMeters: 1000,
      durationSeconds: 300,
      points: [LatLng(10, 106), LatLng(10.001, 106), LatLng(10.001, 106.001)],
      steps: [
        OutdoorRouteStep(
          instruction: 'Đi thẳng',
          maneuver: 'straight',
          points: [LatLng(10, 106), LatLng(10.001, 106)],
          distanceMeters: 111,
          durationSeconds: 60,
        ),
        OutdoorRouteStep(
          instruction: 'Rẽ trái vào Nguyễn Xiển',
          maneuver: 'left',
          points: [LatLng(10.001, 106), LatLng(10.001, 106.001)],
          distanceMeters: 109,
          durationSeconds: 60,
        ),
      ],
    ),
  );
  final now = DateTime.utc(2026, 10, 19);
  g.update(
    position: const LatLng(10, 106),
    accuracy: 5,
    timestamp: now,
    now: now,
  );
  return g;
}

void main() {
  test(
    'instruction copy splits only explicit maneuvers without inventing streets',
    () {
      OutdoorGuidanceProgress progress(String instruction, double distance) =>
          OutdoorGuidanceProgress(
            stepIndex: 0,
            instruction: instruction,
            maneuver: 'right',
            toManeuverMeters: distance,
            remainingMeters: 500,
            remainingSeconds: 120,
          );
      expect(
        OutdoorGuidanceBanner.instructionCopy(
          progress('Rẽ phải vào Nguyễn Chí Thanh', 30),
        ),
        ('Rẽ phải sau 30 m', 'Vào Nguyễn Chí Thanh'),
      );
      expect(
        OutdoorGuidanceBanner.instructionCopy(
          progress('Quay đầu để vào Đường A', 10),
        ),
        ('Quay đầu ngay phía trước', 'Để vào Đường A'),
      );
      expect(
        OutdoorGuidanceBanner.instructionCopy(progress('Hướng sang phải', 50)),
        ('Sau 50 m', 'Hướng sang phải'),
      );
    },
  );
  setUpAll(() async {
    await (FontLoader(
      'Geist',
    )..addFont(rootBundle.load('assets/fonts/Geist-Regular.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final size in [
    const Size(320, 640),
    const Size(393, 820),
    const Size(740, 360),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('guidance banner and stop fit $size $scale', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var stops = 0;
        var backs = 0;
        final g = guidance();
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(fontFamily: 'Geist'),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Builder(
              builder: (context) => RepaintBoundary(
                key: const ValueKey('preview'),
                child: Scaffold(
                  body: LayoutBuilder(
                    builder: (context, box) => Stack(
                      children: [
                        const Positioned.fill(
                          child: ColoredBox(color: Color(0xFFD7E9E5)),
                        ),
                        Align(
                          alignment: Alignment.topCenter,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                            child: SizedBox(
                              height: outdoorBannerHeight(
                                context,
                                box.maxHeight,
                              ),
                              width: double.infinity,
                              child: OutdoorGuidanceBanner(
                                guidance: g,
                                destination: 'Wayflo Demo Mall',
                                onBack: () => backs++,
                                backLabel: 'Quay lại chi tiết',
                              ),
                            ),
                          ),
                        ),
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: SizedBox(
                            height: outdoorRoutePanelHeight(
                              context,
                              box.maxHeight,
                            ),
                            width: double.infinity,
                            child: OutdoorRoutePanel(
                              destination: 'Wayflo Demo Mall',
                              distance: '220 m',
                              duration: '2 phút',
                              status: 'Thời gian ước tính',
                              remaining: true,
                              onStop: () => stops++,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Vào Nguyễn Xiển'), findsOneWidget);
        expect(find.text('Rẽ trái sau 120 m'), findsOneWidget);
        expect(find.text('Chỉ đường ngoài trời'), findsNothing);
        expect(
          tester
              .widget<Material>(
                find.byKey(const ValueKey('outdoor-guidance-surface')),
              )
              .color,
          WayFloTokens.ink,
        );
        expect(find.byTooltip('Quay lại chi tiết'), findsNothing);
        expect(backs, 0);
        await tester.tap(find.text('Dừng'));
        await tester.pumpAndSettle();
        expect(stops, 1);
        if (const bool.fromEnvironment('OUTDOOR_GUIDANCE_PREVIEW') &&
            size.width == 393 &&
            scale == 1) {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('preview')),
          );
          await tester.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final output = File('build/outdoor-guidance-preview/guidance.png');
            output.parent.createSync(recursive: true);
            output.writeAsBytesSync(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
      });
    }
  }
  testWidgets('hides turn text for stale GPS and during rerouting', (
    tester,
  ) async {
    final g = guidance();
    Future<void> show({bool rerouting = false}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OutdoorGuidanceBanner(
              guidance: g,
              destination: 'Mall',
              rerouting: rerouting,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show(rerouting: true);
    expect(find.text('Đang tính lại tuyến'), findsOneWidget);
    expect(find.text('Vào Nguyễn Xiển'), findsNothing);
    g.expire(DateTime.utc(2026, 10, 19, 0, 0, 15));
    await show();
    expect(find.text('Tín hiệu GPS chưa ổn định'), findsOneWidget);
    expect(find.text('Vào Nguyễn Xiển'), findsNothing);
  });
}
