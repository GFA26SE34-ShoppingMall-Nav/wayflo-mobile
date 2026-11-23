import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/incidents/data/incident_location.dart';
import 'package:wayflo_mobile/features/incidents/data/incident_source.dart';
import 'package:wayflo_mobile/features/incidents/presentation/incident_location_picker_page.dart';
import 'package:wayflo_mobile/features/incidents/presentation/incident_report_page.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'support/fake_map_source.dart';

class PointMapSource extends FakeMapSource {
  PointMapSource({super.floors, super.failWith});
  bool failFloor = false;
  bool empty = false;
  Future<List<MapSpace>>? floorOne;
  @override
  Future<List<MapSpace>> getSpaces(String buildingId, MapFloor floor) async {
    if (floor.floorId == 'f1' && floorOne != null) return floorOne!;
    if (failFloor) throw const NetworkException();
    if (empty) return [];
    return [
      MapSpace(
        spaceId: 'room',
        engineKey: 'room',
        floorId: floor.floorId,
        anchorX: 150,
        anchorY: -150,
        poiId: 'p',
        poiName: 'Gian tham chiếu',
        geometry: const {
          'type': 'Polygon',
          'coordinates': [
            [
              [100, -200],
              [300, -200],
              [300, -100],
              [100, -100],
              [100, -200],
            ],
          ],
        },
      ),
    ];
  }
}

class StoreInFloorSource extends PointMapSource {
  @override
  Future<List<MapSpace>> getSpaces(String buildingId, MapFloor floor) async => [
    MapSpace(
      spaceId: 'hall',
      engineKey: 'hall',
      floorId: floor.floorId,
      anchorX: 500,
      anchorY: -500,
      geometry: const {
        'type': 'Polygon',
        'coordinates': [
          [
            [0, -1000],
            [1000, -1000],
            [1000, 0],
            [0, 0],
            [0, -1000],
          ],
        ],
      },
    ),
    ...await super.getSpaces(buildingId, floor),
  ];
}

class Reports implements IncidentSource {
  IncidentCreateInput? sent;
  String? building;
  @override
  Future<Map<String, dynamic>> create(
    String buildingId,
    IncidentCreateInput input,
  ) async {
    building = buildingId;
    sent = input;
    return {'incidentReportId': 'r'};
  }

  @override
  Future<void> cancel(String reportId) async {}
  @override
  Future<Map<String, dynamic>> detail(String reportId) async => {};
  @override
  Future<List<Map<String, dynamic>>> mine({
    int page = 0,
    int size = 20,
  }) async => [];
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

bool canConfirm(WidgetTester tester) =>
    tester
        .widget<AppPrimaryButton>(
          find.widgetWithText(AppPrimaryButton, 'Xác nhận vị trí'),
        )
        .onPressed !=
    null;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final (size, scale) in [
    (const Size(320, 640), 2.0),
    (const Size(740, 360), 2.0),
  ]) {
    testWidgets('point picker fits $size with text scale $scale', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: IncidentLocationPickerPage(
            buildingId: 'b',
            buildingName: 'Tòa nhà A',
            dataSource: PointMapSource(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final map = find.byType(IncidentPlanView);
      expect(map, findsOneWidget);
      expect(tester.getSize(map), size);
      expect(find.byTooltip('Phóng to bản đồ'), findsNothing);
      expect(canConfirm(tester), isFalse);
      await tester.ensureVisible(find.text('Xác nhận vị trí'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('point selection stays in the drawing frame after zoom and pan', (
    tester,
  ) async {
    final source = PointMapSource();
    final floor = FakeMapSource.defaultFloors.first;
    final plan = IncidentFloorPlan(
      spaces: await source.getSpaces('b', floor),
      structure: await source.getStructure('b', floor),
    );
    final camera = TransformationController(
      Matrix4.diagonal3Values(2, 2, 1)..setTranslationRaw(-100, -80, 0),
    );
    addTearDown(camera.dispose);
    Offset? picked;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              height: 400,
              child: IncidentPlanView(
                plan: plan,
                onPick: (point) => picked = point,
                transformationController: camera,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final map = find.byKey(const ValueKey('incident-plan-canvas'));
    final center = tester.getCenter(map);
    final first = await tester.startGesture(
      center - const Offset(45, 0),
      pointer: 1,
    );
    final second = await tester.startGesture(
      center + const Offset(45, 0),
      pointer: 2,
    );
    await first.moveTo(center - const Offset(36, 28));
    await tester.pump();
    await second.moveTo(center + const Offset(36, 28));
    await tester.pump();
    await first.moveTo(center - const Offset(22, 40));
    await second.moveTo(center + const Offset(22, 40));
    await first.up();
    await second.up();
    await tester.pumpAndSettle();
    expect(camera.value.storage[1], closeTo(0, .00001));
    expect(camera.value.storage[4], closeTo(0, .00001));
    final projection = IncidentPlanProjection(
      plan.bounds!,
      const Size(360, 400),
    );
    const point = Offset(180, -140);
    final inCanvas = projection.toCanvas(point);
    final transformed = MatrixUtils.transformPoint(camera.value, inCanvas);
    await tester.tapAt(
      tester.getTopLeft(find.byKey(const ValueKey('incident-plan-canvas'))) +
          transformed,
    );
    await tester.pumpAndSettle();
    expect(picked!.dx, closeTo(point.dx, .00001));
    expect(picked!.dy, closeTo(point.dy, .00001));
    final selectedBeforeReset = picked;
    await tester.tap(find.byKey(const ValueKey('incident-recenter-control')));
    await tester.pumpAndSettle();
    expect(camera.value, Matrix4.identity());
    expect(picked, selectedBeforeReset);
  });

  testWidgets('store logos stay visible and names appear only when zoomed in', (
    tester,
  ) async {
    final source = PointMapSource();
    final floor = FakeMapSource.defaultFloors.first;
    final original = (await source.getSpaces('b', floor)).first;
    final plan = IncidentFloorPlan(
      spaces: [
        for (final item in [
          ('innisfree', 'Innisfree', 190.0),
          ('tous', 'Tous les Jours', 150.0),
        ])
          MapSpace(
            spaceId: item.$1,
            engineKey: item.$1,
            floorId: floor.floorId,
            anchorX: item.$3,
            anchorY: -150,
            poiId: item.$1,
            poiName: item.$2,
            geometry: original.geometry,
          ),
        MapSpace(
          spaceId: 'kiosk-space',
          engineKey: 'kiosk-space',
          floorId: floor.floorId,
          anchorX: 220,
          anchorY: -150,
          kioskId: 'k1',
          kioskName: 'Kiosk sảnh chính',
          geometry: original.geometry,
        ),
      ],
      structure: await source.getStructure('b', floor),
    );
    final camera = TransformationController();
    addTearDown(camera.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              height: 400,
              child: IncidentPlanView(
                plan: plan,
                onPick: (_) {},
                transformationController: camera,
              ),
            ),
          ),
        ),
      ),
    );
    for (final scale in [2.5, 1.4, 1.0, 2.5]) {
      camera.value = Matrix4.diagonal3Values(scale, scale, 1)
        ..setTranslationRaw(180 * (1 - scale), 200 * (1 - scale), 0);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('incident-poi-innisfree')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('incident-poi-tous')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('incident-poi-kiosk-k1')),
        findsOneWidget,
      );
      expect(
        find.text('Kiosk sảnh chính'),
        scale >= 2.2 ? findsOneWidget : findsNothing,
      );
      expect(
        find.text('Innisfree'),
        scale >= 2.2 ? findsOneWidget : findsNothing,
      );
      expect(
        find.text('Tous les Jours'),
        scale >= 2.2 ? findsOneWidget : findsNothing,
      );
    }
  });

  testWidgets('pin keeps its size and stays on the point when zoomed', (
    tester,
  ) async {
    final source = PointMapSource();
    final floor = FakeMapSource.defaultFloors.first;
    final plan = IncidentFloorPlan(
      spaces: await source.getSpaces('b', floor),
      structure: await source.getStructure('b', floor),
    );
    final camera = TransformationController();
    addTearDown(camera.dispose);
    const point = Offset(180, -140);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              height: 400,
              child: IncidentPlanView(
                plan: plan,
                point: point,
                onPick: (_) {},
                transformationController: camera,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final pin = find.byKey(const ValueKey('incident-plan-pin'));
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('incident-plan-transform')),
        matching: pin,
      ),
      findsNothing,
    );
    final inCanvas = IncidentPlanProjection(
      plan.bounds!,
      const Size(360, 400),
    ).toCanvas(point);
    camera.value = Matrix4.diagonal3Values(2, 2, 1)
      ..setTranslationRaw(-100, -80, 0);
    await tester.pump();
    final canvas = find.byKey(const ValueKey('incident-plan-canvas'));
    final projected = MatrixUtils.transformPoint(camera.value, inCanvas);
    expect(
      tester.getTopLeft(pin) + const Offset(12, 18),
      tester.getTopLeft(canvas) + projected,
    );
    expect(
      pin,
      paints
        ..circle(x: 12, y: 18, radius: 11)
        ..circle(x: 12, y: 18, radius: 7)
        ..circle(x: 12, y: 18, radius: 5.5),
    );
  });

  testWidgets(
    'building map exposes a point-only report action without selecting a POI',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Building3DPage(
            building: const BuildingModel(
              id: 'b',
              name: 'Tòa nhà A',
              address: '',
              latitude: null,
              longitude: null,
            ),
            dataSource: PointMapSource(),
            mapBuilder: (_, controller, onTap) => const SizedBox.expand(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final reportAction = find.byKey(const ValueKey('map-incident-control'));
      final recenterAction = find.byKey(const ValueKey('map-recenter-control'));
      expect(find.byIcon(Icons.report_outlined), findsOneWidget);
      expect(find.byIcon(Icons.flag_outlined), findsNothing);
      expect(
        tester.getCenter(reportAction).dx,
        tester.getCenter(recenterAction).dx,
      );
      expect(
        tester.getBottomLeft(reportAction).dy,
        lessThan(tester.getTopLeft(recenterAction).dy),
      );
      await tester.tap(find.byTooltip('Báo cáo sự cố'));
      await tester.pumpAndSettle();
      final report = tester.widget<IncidentReportPage>(
        find.byType(IncidentReportPage),
      );
      expect(report.buildingId, 'b');
      expect(find.text('Chọn điểm trên bản đồ'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'tap a point, replace it and switch floors without retaining the previous point',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: IncidentLocationPickerPage(
            buildingId: 'b',
            dataSource: PointMapSource(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(canConfirm(tester), isFalse);
      final canvas = find.byKey(const ValueKey('incident-plan-canvas'));
      await tester.tapAt(tester.getCenter(canvas));
      await tester.pumpAndSettle();
      expect(canConfirm(tester), isTrue);
      expect(find.text('Đã chọn điểm trên Tầng 1'), findsOneWidget);
      await tester.tapAt(tester.getCenter(canvas) + const Offset(10, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Chọn tầng'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('incident-display-floor-f2')));
      await tester.pumpAndSettle();
      expect(canConfirm(tester), isFalse);
      expect(
        find.text('Chạm để đặt ghim · Kéo để di chuyển, hai ngón để thu phóng'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'opened from a store, the map zooms into it with the point in its room',
    (tester) async {
      IncidentLocation? confirmed;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => confirmed = await Navigator.of(context)
                  .push<IncidentLocation>(
                    MaterialPageRoute(
                      builder: (_) => IncidentLocationPickerPage(
                        buildingId: 'b',
                        initialFloorId: 'f2',
                        focusPoiId: 'p',
                        dataSource: StoreInFloorSource(),
                      ),
                    ),
                  ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(canConfirm(tester), isTrue);
      expect(find.text('Đã chọn điểm trên Tầng 2'), findsOneWidget);
      final viewer = tester.widget<Transform>(
        find.byKey(const ValueKey('incident-plan-transform')),
      );
      expect(viewer.transform.getMaxScaleOnAxis(), greaterThan(1));
      await tester.ensureVisible(find.text('Xác nhận vị trí'));
      await tester.tap(find.text('Xác nhận vị trí'));
      await tester.pumpAndSettle();
      expect(confirmed!.floorId, 'f2');
      expect(confirmed!.x, 150);
      expect(confirmed!.y, -150);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'complete report sends confirmed floor and raw X/Y without any POI link',
    (tester) async {
      final old = AppDependencies.incidents;
      final reports = Reports();
      AppDependencies.incidents = reports;
      addTearDown(() => AppDependencies.incidents = old);
      await tester.pumpWidget(
        MaterialApp(
          home: IncidentReportPage(
            buildingId: 'b',
            buildingName: 'Tòa nhà A',
            initialFloorId: 'f2',
            mapSource: PointMapSource(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Chọn điểm trên bản đồ'));
      expect(
        find.text('Chạm để đặt ghim · Kéo để di chuyển, hai ngón để thu phóng'),
        findsOneWidget,
      );
      await tester.tapAt(
        tester.getCenter(find.byKey(const ValueKey('incident-plan-canvas'))),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xác nhận vị trí'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Chọn loại sự cố'));
      await tapVisible(tester, find.text('Thiết bị hỏng'));
      await tester.enterText(
        find.byKey(const ValueKey('incident-description')),
        'Thang cuốn bị hỏng',
      );
      await tester.enterText(
        find.byKey(const ValueKey('incident-location-note')),
        'Cạnh lối đi',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gửi báo cáo'));
      await tester.pumpAndSettle();
      expect(reports.building, 'b');
      expect(reports.sent!.floorId, 'f2');
      expect(reports.sent!.x, closeTo(200, .001));
      expect(reports.sent!.y, closeTo(-150, .001));
      expect(reports.sent!.category, 'FACILITY_BROKEN');
      expect(reports.sent!.locationNote, 'Cạnh lối đi');
      expect(find.text('Đã gửi báo cáo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'no point prevents submission; cancelling location change keeps the confirmed point and draft',
    (tester) async {
      var calls = 0;
      IncidentLocation? picked;
      final location = const IncidentLocation(
        buildingId: 'b',
        floorId: 'f1',
        floorName: 'Tầng 1',
        x: 0,
        y: -10,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: IncidentReportPage(
            buildingId: 'b',
            locationPicker: (_, current) async => picked,
            demoSender: (draft) async {
              calls++;
              expect(draft.location, location);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Chọn loại sự cố'));
      await tapVisible(tester, find.text('Sự cố khác'));
      await tester.enterText(
        find.byKey(const ValueKey('incident-description')),
        'Bản nháp',
      );
      await tester.tap(find.text('Gửi báo cáo'));
      await tester.pumpAndSettle();
      expect(calls, 0);
      expect(
        find.text('Vui lòng chọn điểm xảy ra sự cố trên bản đồ.'),
        findsOneWidget,
      );
      expect(find.text('Chọn điểm trên bản đồ').hitTestable(), findsOneWidget);
      picked = location;
      await tapVisible(tester, find.text('Chọn điểm trên bản đồ'));
      picked = null;
      await tapVisible(tester, find.text('Đổi vị trí'));
      expect(find.text('Điểm đã chọn · Tầng 1'), findsOneWidget);
      expect(find.text('Bản nháp'), findsOneWidget);
      await tester.tap(find.text('Gửi báo cáo'));
      await tester.pumpAndSettle();
      expect(calls, 1);
    },
  );

  testWidgets(
    'failed floor loads can retry and empty geometry never creates a default point',
    (tester) async {
      final source = PointMapSource()..failFloor = true;
      await tester.pumpWidget(
        MaterialApp(
          home: IncidentLocationPickerPage(buildingId: 'b', dataSource: source),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Không tải được mặt bằng tầng này.'), findsOneWidget);
      expect(canConfirm(tester), isFalse);
      source.failFloor = false;
      source.empty = true;
      await tester.tap(find.text('Thử lại'));
      await tester.pumpAndSettle();
      expect(find.textContaining('chưa có mặt bằng'), findsOneWidget);
      expect(canConfirm(tester), isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('an unpublished building shows a clear empty state', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: IncidentLocationPickerPage(
          buildingId: 'b',
          dataSource: PointMapSource(floors: []),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('chưa có bản đồ được công bố'), findsOneWidget);
    expect(find.text('Xác nhận vị trí'), findsNothing);
  });

  testWidgets(
    'a late response from the previous floor cannot replace the selected floor or point',
    (tester) async {
      final delayed = Completer<List<MapSpace>>();
      final source = PointMapSource()..floorOne = delayed.future;
      await tester.pumpWidget(
        MaterialApp(
          home: IncidentLocationPickerPage(buildingId: 'b', dataSource: source),
        ),
      );
      await tester.pump();
      await tester.pump();
      await tester.tap(find.byTooltip('Chọn tầng'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(const ValueKey('incident-display-floor-f2')));
      await tester.pumpAndSettle();
      final canvas = find.byKey(const ValueKey('incident-plan-canvas'));
      await tester.tapAt(tester.getCenter(canvas));
      await tester.pumpAndSettle();
      expect(find.text('Đã chọn điểm trên Tầng 2'), findsOneWidget);
      delayed.complete([]);
      await tester.pumpAndSettle();
      expect(find.text('Đã chọn điểm trên Tầng 2'), findsOneWidget);
      expect(canConfirm(tester), isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}
