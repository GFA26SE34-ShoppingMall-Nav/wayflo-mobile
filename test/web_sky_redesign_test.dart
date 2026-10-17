import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/app/theme/sky_visuals.dart';
import 'package:wayflo_mobile/core/widgets/app_feedback.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:wayflo_mobile/core/widgets/sky_mobile_page.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_map_remote_data_source.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/building/presentation/map3d/indoor_geojson.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_home_page.dart';
import 'staff_ui_test.dart' as fixtures;

void main() {
  setUpAll(() async {
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    final font = FontLoader('Geist');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(
        Future.value(
          ByteData.sublistView(
            File('assets/fonts/Geist-$weight.ttf').readAsBytesSync(),
          ),
        ),
      );
    }
    await font.load();
  });

  test(
    'Web primary, secondary and danger share dashboard 8px geometry and a painted layer',
    () {
      for (final style in [
        SkyVisuals.actionStyle(),
        SkyVisuals.actionStyle(secondary: true),
        SkyVisuals.actionStyle(danger: true),
      ]) {
        expect(
          style.shape!.resolve({}),
          const RoundedRectangleBorder(borderRadius: WfDashRadius.all),
        );
        expect(style.backgroundBuilder, isNotNull);
        expect(
          style.minimumSize!.resolve({})!.height,
          greaterThanOrEqualTo(48),
        );
        expect(
          style.foregroundColor!.resolve({WidgetState.disabled}),
          WfDashButtons.disabledText,
        );
      }
      expect(AppTheme.light.textTheme.bodyMedium!.fontFamily, 'Geist');
    },
  );

  test(
    'Map category colours come from real paginated POI metadata, in web sort order',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
      final pages = <int>[];
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            Object data;
            if (options.path.endsWith('/poi-categories')) {
              data = [
                {'categoryId': 'b', 'name': 'Ẩm thực'},
                {'categoryId': 'a', 'name': 'Mua sắm'},
              ];
            } else {
              final page = options.queryParameters['page'] as int;
              pages.add(page);
              data = {
                'content': [
                  {
                    'poiId': 'p$page',
                    'poiName': 'POI $page',
                    'categoryId': page == 0 ? 'a' : 'b',
                  },
                ],
                'last': page == 1,
                'totalElements': 2,
              };
            }
            handler.resolve(
              Response(
                requestOptions: options,
                data: {'success': true, 'data': data},
              ),
            );
          },
        ),
      );
      expect(await BuildingMapRemoteDataSource(dio).getPoiColors('building'), {
        'p0': '#fdba8c',
        'p1': '#93b8f8',
      });
      expect(pages, [0, 1]);
      dio.close();
    },
  );

  test('2D uses the same category, vacant and corridor palette as Web 3D', () {
    MapSpace space(String type, [String? poi]) => MapSpace(
      spaceId: 's',
      engineKey: 's',
      floorId: 'f',
      geometry: const {},
      anchorX: 0,
      anchorY: 0,
      spaceType: type,
      poiId: poi,
    );
    expect(
      roomColor(space('room', 'p'), poiColors: {'p': '#fdba8c'}),
      '#fdba8c',
    );
    expect(roomColor(space('room')), '#dbe1ea');
    expect(roomColor(space('room', 'p')), '#93b8f8');
    expect(roomColor(space('corridor')), '#f6f2e9');
    expect(roomColor(space('restroom')), '#c4b5fd');
    expect(wallColor, '#f1f4f8');
  });

  for (final width in [320.0, 390.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'Sky Glass controls retain readable Vietnamese at $width / $scale',
        (t) async {
          t.view.physicalSize = Size(width, 844);
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.resetPhysicalSize);
          addTearDown(t.view.resetDevicePixelRatio);
          await t.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: RepaintBoundary(
                key: const ValueKey('capture'),
                child: Scaffold(
                  body: DiscoveryTheme(
                    child: SkyBackdrop(
                      child: SafeArea(
                        child: ListView(
                          padding: const EdgeInsets.all(20),
                          children: [
                            const Text(
                              'Khám phá WayFlo',
                              style: WfType.pageTitle,
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Không gian mới, trải nghiệm liền mạch.',
                              style: WfType.bodySmall,
                            ),
                            const SizedBox(height: 24),
                            const SkyCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Một điểm đến, nhiều trải nghiệm',
                                    style: WfType.sectionTitle,
                                  ),
                                  SizedBox(height: 12),
                                  TextField(
                                    decoration: InputDecoration(
                                      labelText: 'Tìm cửa hàng, tiện ích',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            AppPrimaryButton(
                              text: 'Khám phá tòa nhà',
                              onPressed: () {},
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed: () {},
                              child: const Text('Xem lộ trình'),
                            ),
                            const SizedBox(height: 12),
                            const AppPrimaryButton(
                              text: 'Chưa có điểm đến',
                              onPressed: null,
                            ),
                            const SizedBox(height: 20),
                            const AppInlineNotice(
                              'Thông tin luôn được tải từ tòa nhà.',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
          if (width == 390 &&
              scale == 1 &&
              const bool.fromEnvironment('SKY_WEB_PREVIEWS')) {
            await capture(t, 'components');
          }
        },
      );
    }
  }

  testWidgets('Staff hero, shifts and navigation use the real bundled font', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: RepaintBoundary(
          key: const ValueKey('capture'),
          child: StaffHomePage(
            source: fixtures.FakeStaff(),
            clock: () => fixtures.today,
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    if (const bool.fromEnvironment('SKY_WEB_PREVIEWS')) {
      await capture(t, 'staff');
    }
  });

  testWidgets('Reduced motion stops press animation, without losing callback', (
    t,
  ) async {
    var taps = 0;
    await t.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: SkyPress(
              child: TextButton(
                onPressed: () => taps++,
                child: const Text('Mở'),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Mở'));
    await t.pumpAndSettle();
    expect(taps, 1);
    expect(t.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
  });
}

Future<void> capture(WidgetTester t, String name) async {
  final boundary = t.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('capture')),
  );
  final original = debugDisableShadows;
  try {
    debugDisableShadows = false;
    boundary.markNeedsPaint();
    await t.pump();
    await t.runAsync(() async {
      final frame = await boundary.toImage(pixelRatio: 2);
      final bytes = await frame.toByteData(format: ui.ImageByteFormat.png);
      final file = File('build/web-sky-preview/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      frame.dispose();
    });
  } finally {
    debugDisableShadows = original;
  }
}
