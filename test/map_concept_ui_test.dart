import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/home/presentation/home_building_marker.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/map_load_state.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/map_building_preview.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/route_panels.dart';
import 'support/fake_route_source.dart';

void main() {
  test('marker uses short name while the building keeps its full name', () {
    final building = BuildingModel.fromJson({
      'id': 'grand-park',
      'name': 'Vincom Mega Mall Grand Park',
      'shortName': 'Vincom Grand Park',
    });
    expect(building.name, 'Vincom Mega Mall Grand Park');
    expect(
      buildingMarkerName(building.name, building.shortName),
      'Vincom Grand Park',
    );
    expect(
      buildingMarkerName('Vincom Center Đồng Khởi', null),
      'Vincom Đồng Khởi',
    );
    expect(buildingMarkerName('Vincom Plaza', null), 'Vincom Plaza');
  });

  setUpAll(() async {
    final fonts = FontLoader('Geist')
      ..addFont(
        Future.value(
          ByteData.sublistView(
            File('assets/fonts/Geist-Regular.ttf').readAsBytesSync(),
          ),
        ),
      );
    await fonts.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  final cases = <String, Widget Function()>{
    'loading': () => const MapLoadState(
      title: 'Đang tải bản đồ 3D',
      message: 'Đang tải mặt bằng tòa nhà…',
    ),
    'error': () => MapLoadState(
      title: 'Chưa thể tải bản đồ',
      message: 'Không kết nối được máy chủ. Kiểm tra mạng rồi thử lại.',
      icon: Icons.cloud_off_outlined,
      onRetry: () {},
    ),
    'building-preview': () => Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: MapBuildingPreview(
          name: 'Wayflo Demo Mall',
          address: 'Thủ Đức, TP. Hồ Chí Minh',
          on3d: () {},
          onDirections: () {},
          saved: false,
          onSaved: () {},
        ),
      ),
    ),
    'route-overview': () => Column(
      children: [
        const Expanded(child: ColoredBox(color: Color(0xFFF3F5F7))),
        RouteOverviewPanel(
          controller: idleRouteController(),
          route: twoFloorRoute(),
          floorTitles: const {'f1': 'Tầng G', 'f2': 'Tầng 1'},
          shownFloorId: 'f1',
          onFloor: (_) {},
          onStart: () {},
          onChange: () {},
          onClose: () {},
        ),
      ],
    ),
  };
  for (final entry in cases.entries) {
    for (final large in [false, true]) {
      testWidgets('${entry.key} opaque map UI, large=$large', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = large
            ? const Size(320, 640)
            : const Size(390, 844);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(large ? 1.8 : 1),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: DashVisitorTheme(
              child: Scaffold(
                body: RepaintBoundary(
                  key: const ValueKey('map-concept-preview'),
                  child: ColoredBox(
                    color: const Color(0xFFF3F5F7),
                    child: SizedBox.expand(child: entry.value()),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
        expect(find.byType(BackdropFilter), findsNothing);
        if (entry.key == 'error') expect(find.text('Thử lại'), findsOneWidget);
        if (!large && const bool.fromEnvironment('MAP_CONCEPT_PREVIEWS')) {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('map-concept-preview')),
          );
          await tester.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final file = File('build/map-concept-preview/${entry.key}.png');
            await file.parent.create(recursive: true);
            await file.writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
  testWidgets('preview actions are wired and retain >=48px touch targets', (
    tester,
  ) async {
    var opens = 0, directions = 0, saves = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: DashVisitorTheme(
          child: Scaffold(
            body: Center(
              child: MapBuildingPreview(
                name: 'Mall',
                address: 'Address',
                on3d: () => opens++,
                onDirections: () => directions++,
                saved: false,
                onSaved: () => saves++,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Xem 3D'));
    await tester.tap(find.text('Chỉ đường'));
    await tester.tap(find.byTooltip('Lưu tòa nhà'));
    expect([opens, directions, saves], [1, 1, 1]);
    expect(
      tester.getSize(find.widgetWithText(FilledButton, 'Chỉ đường')).height,
      greaterThanOrEqualTo(48),
    );
  });
}
