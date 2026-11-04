import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/indoor_directory_action.dart';
import 'package:wayflo_mobile/core/widgets/indoor_place_labels.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
import 'package:wayflo_mobile/features/navigation/presentation/pages/route_setup_page.dart';
import 'package:wayflo_mobile/features/navigation/presentation/start_point_source.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/poi_detail_sheet.dart';
import 'support/fake_route_source.dart';
import 'support/fake_map_source.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';

class _StartSource implements StartPointSource {
  @override
  String get label => 'Quét mã QR tại tòa nhà';
  @override
  String get hint => 'Dùng mã QR gần bạn';
  @override
  IconData get icon => Icons.qr_code_scanner;
  @override
  bool get available => true;
  @override
  String? get unavailableMessage => null;
  @override
  Future<StartPoint?> pick(BuildContext context) async => const StartPoint(
    endpoint: PoiEndpoint('start'),
    title: 'Cửa vào',
    subtitle: 'Tầng trệt',
  );
}

void main() {
  testWidgets('directory separates floors and shows store icons', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Building3DPage(
          building: const BuildingModel(
            id: 'test-building',
            name: 'Mall',
            address: '',
            latitude: 0,
            longitude: 0,
          ),
          dataSource: FakeMapSource(),
          defaultRouteMode: RouteMode.fastest,
          mapBuilder: (_, _, _) => const SizedBox.expand(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await openIndoorDirectory(tester);
    await tester.tap(find.byKey(const ValueKey('indoor-explore-all')));
    await tester.pumpAndSettle();
    final list = find.byType(ListView).last;
    final firstHeading = find.byKey(
      const ValueKey('indoor-floor-section:Tầng 1'),
    );
    expect(firstHeading, findsOneWidget);
    expect(find.byIcon(Icons.storefront_outlined), findsWidgets);
    expect(
      tester.getTopLeft(firstHeading).dy,
      lessThan(tester.getTopLeft(find.text('Highlands Coffee')).dy),
    );
    await tester.scrollUntilVisible(
      find.text('Haidilao'),
      80,
      scrollable: find.descendant(of: list, matching: find.byType(Scrollable)),
    );
    expect(
      find.byKey(const ValueKey('indoor-floor-section:Tầng 2')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
  test(
    'visitor labels remove geometry types and localize floor without changing IDs',
    () {
      expect(indoorFloorLabel('Ground Floor'), 'Tầng trệt');
      expect(indoorFloorLabel('Tầng G'), 'Tầng trệt');
      expect(indoorFloorLabel('Second Floor'), 'Tầng 2');
      expect(indoorCategoryLabel('room'), isNull);
      expect(indoorCategoryLabel('Cà phê'), 'Cà phê');
      final poi = PoiDetail.fromJson({
        'poiId': 'p',
        'images': ['https://example.com/cafe.jpg', 'file:///invalid', ''],
      });
      expect(poi.images, ['https://example.com/cafe.jpg']);
    },
  );

  for (final scale in [1.0, 1.5]) {
    testWidgets(
      'route setup labels, disabled CTA and source selection at scale $scale',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final controller = RouteController(
          buildingId: 'b',
          destination: const RouteDestination(
            poiId: 'end',
            name: 'Cộng Cà Phê',
            floorTitle: 'Ground Floor',
          ),
          dataSource: FakeRouteSource(),
        );
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: RouteSetupPage(
              controller: controller,
              sources: [_StartSource()],
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Điểm xuất phát'), findsOneWidget);
        expect(find.text('Điểm đến'), findsOneWidget);
        expect(find.textContaining('· Tầng trệt'), findsOneWidget);
        expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull,
        );
        await tester.ensureVisible(find.text('Quét mã QR tại tòa nhà'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Quét mã QR tại tòa nhà'));
        await tester.pumpAndSettle();
        expect(controller.start?.title, 'Cửa vào');
        expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNotNull,
        );
        expect(find.text('Chọn điểm xuất phát để tiếp tục'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('POI hours expand and fixed directions stay reachable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var directions = 0;
    var reports = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              PoiDetailSheet(
                name: 'Cộng Cà Phê',
                floorTitle: 'Ground Floor',
                now: DateTime(2026, 10, 26, 10),
                onClose: () {},
                onDirections: () => directions++,
                onReport: () => reports++,
                detail: const PoiDetail(
                  poiId: 'p',
                  name: 'Cộng Cà Phê',
                  floorId: 'g',
                  categoryName: 'Cà phê',
                  description: 'Không gian gặp gỡ bạn bè.',
                  openingHours: {
                    'daily': [
                      ['08:00', '22:30'],
                    ],
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final scroll = find.byKey(const ValueKey('poi-details-scroll'));
    await tester.drag(scroll, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('poi-report-action')));
    await tester.pumpAndSettle();
    expect(reports, 1);
    expect(find.text('Vị trí'), findsNothing);
    expect(find.text('Danh mục'), findsNothing);
    expect(find.text('Tầng trệt'), findsOneWidget);
    expect(find.text('Thứ hai'), findsNothing);
    await tester.ensureVisible(find.text('Giờ mở cửa'));
    await tester.tap(find.text('Giờ mở cửa'));
    await tester.pumpAndSettle();
    expect(find.text('Thứ hai'), findsOneWidget);
    await tester.tap(find.text('Chỉ đường'));
    expect(directions, 1);
    expect(tester.takeException(), isNull);
  });
}
