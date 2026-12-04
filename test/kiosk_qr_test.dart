import 'package:wayflo_mobile/features/building/data/datasources/building_poi_source.dart';
import 'building_poi_ui_test.dart' show FakePois;
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
import 'package:wayflo_mobile/features/navigation/presentation/pages/route_setup_page.dart';
import 'support/indoor_directory_action.dart';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/map3d/indoor_geojson.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/kiosk_sheet.dart';
import 'package:wayflo_mobile/features/start_point/data/parse_start_point_code.dart';
import 'package:wayflo_mobile/features/start_point/data/start_point_models.dart';
import 'package:wayflo_mobile/features/start_point/data/start_point_remote_data_source.dart';
import 'package:wayflo_mobile/features/start_point/presentation/qr_scan_page.dart';

import 'support/fake_map_source.dart';
import 'support/fake_route_source.dart';

const _building = BuildingModel(
  id: 'test-building',
  name: 'Vincom Mega Mall',
  address: '161 Xa lộ Hà Nội',
  latitude: 10.8,
  longitude: 106.7,
);

final _monday10 = DateTime(2026, 10, 5, 10);

ResolvedStartPoint _spot({
  String buildingId = 'test-building',
  String label = 'Sảnh chính cạnh thang cuốn',
  String? landmark = 'Zara',
}) => ResolvedStartPoint(
  code: 'K7Q2M9XP',
  buildingId: buildingId,
  buildingName: buildingId == 'test-building' ? 'Vincom Mega Mall' : 'Toà khác',
  floorId: 'f1',
  floorName: 'Tầng 1',
  floorNumber: '1',
  x: 12.5,
  y: 7.25,
  label: label,
  landmark: landmark,
);

class _FakeStartPoints extends StartPointRemoteDataSource {
  _FakeStartPoints({this.spot, this.failWith}) : super(Dio());

  final ResolvedStartPoint? spot;
  final AppException? failWith;
  final asked = <String>[];

  @override
  Future<ResolvedStartPoint> resolve(String code) async {
    asked.add(code);
    if (failWith != null) throw failWith!;
    return spot!;
  }
}

class _KioskMapSource extends FakeMapSource {
  @override
  Future<List<MapSpace>> getSpaces(String buildingId, MapFloor floor) async {
    final spaces = await super.getSpaces(buildingId, floor);
    if (floor.floorId != 'f1') return spaces;
    return [
      ...spaces,
      MapSpace(
        spaceId: 'k',
        engineKey: 'space:k',
        floorId: floor.floorId,
        geometry: const {},
        anchorX: 0,
        anchorY: 0,
        kioskId: 'kk',
        kioskName: 'Kiosk sảnh chính',
      ),
    ];
  }

  @override
  Future<Map<String, MapKiosk>> getKiosks(String buildingId) async => {
    'kk': const MapKiosk(
      kioskId: 'kk',
      name: 'Kiosk sảnh chính',
      note: 'Đang bảo trì',
    ),
  };
}

ScannerBuilder _cameraThatReads(String raw) =>
    (context, onCode) => _ReadsOnce(raw: raw, onCode: onCode);

class _ReadsOnce extends StatefulWidget {
  const _ReadsOnce({required this.raw, required this.onCode});

  final String raw;
  final void Function(String raw) onCode;

  @override
  State<_ReadsOnce> createState() => _ReadsOnceState();
}

class _ReadsOnceState extends State<_ReadsOnce> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => widget.onCode(widget.raw),
    );
  }

  @override
  Widget build(BuildContext context) => const ColoredBox(color: Colors.black);
}

Widget _page({
  required FakeMapSource map,
  required FakeRouteSource routes,
  _FakeStartPoints? startPoints,
  ScannerBuilder? scanner,
  PreparedRoute? prepared,
  BuildingPoiSource? catalog,
}) => MaterialApp(
  home: Building3DPage(
    building: _building,
    dataSource: map,
    catalogSource: catalog,
    routeDataSource: routes,
    startPointDataSource: startPoints,
    scannerBuilder: scanner,
    preparedRoute: prepared,
    defaultRouteMode: RouteMode.fastest,
    clock: () => _monday10,
    mapBuilder: (context, controller, onTap) =>
        const ColoredBox(color: Colors.white, child: Text('map-surface')),
  ),
);

Future<void> _open(WidgetTester tester, Widget app) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
}

Future<void> _openFromList(WidgetTester tester, String name) async {
  await openIndoorDirectory(tester);
  await tester.scrollUntilVisible(
    find.text(name),
    80,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}

void main() {
  group('start point code', () {
    test(
      'reads a printed QR of any domain, a typed code and a code with a dash',
      () {
        expect(
          parseStartPointCode('https://wayflo.site/s/K7Q2M9XP'),
          'K7Q2M9XP',
        );
        expect(
          parseStartPointCode('http://localhost:5173/s/k7q2m9xp/'),
          'K7Q2M9XP',
        );
        expect(
          parseStartPointCode('https://x.vn/app/s/K7Q2M9XP?utm=1'),
          'K7Q2M9XP',
        );
        expect(parseStartPointCode(' k7q2-m9xp '), 'K7Q2M9XP');
        expect(parseStartPointCode('K7Q2 M9XP'), 'K7Q2M9XP');
      },
    );

    test('refuses what is not a code', () {
      expect(parseStartPointCode(null), isNull);
      expect(parseStartPointCode(''), isNull);
      expect(parseStartPointCode('K7Q2M9X'), isNull);
      expect(parseStartPointCode('K7Q2M9XPA'), isNull);
      expect(parseStartPointCode('https://wayflo.site/pois/K7Q2M9XP'), isNull);
      expect(parseStartPointCode('https://wayflo.site/s/'), isNull);
      expect(parseStartPointCode('https://example.com/watch?v=abc'), isNull);
    });

    test('shows a code in two halves', () {
      expect(formatStartPointCode('K7Q2M9XP'), 'K7Q2-M9XP');
      expect(formatStartPointCode('SHORT'), 'SHORT');
    });
  });

  group('resolving a code', () {
    Dio stub(int status, Object body) =>
        Dio()
          ..httpClientAdapter = _Stub((options) {
            expect(options.path, '/api/v1/start-points/K7Q2M9XP');
            expect(options.queryParameters, isEmpty);
            return ResponseBody.fromString(
              body is String ? body : _json(body),
              status,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          });

    test(
      'turns the answer into a spot with the building and the landmark',
      () async {
        final source = StartPointRemoteDataSource(
          stub(200, {
            'success': true,
            'data': {
              'code': 'K7Q2M9XP',
              'buildingId': 'b1',
              'buildingName': 'Wayflo Demo Mall',
              'floorId': 'f1',
              'floorName': 'Ground Floor',
              'floorNumber': 'G',
              'x': 42.3,
              'y': 17.8,
              'label': 'Sảnh chính',
              'landmark': 'Highlands Coffee',
              'needsCheck': false,
            },
          }),
        );

        final spot = await source.resolve('K7Q2M9XP');

        expect(spot.buildingId, 'b1');
        expect(spot.x, 42.3);
        expect(spot.y, 17.8);
        expect(spot.label, 'Sảnh chính');
        expect(spot.subtitle, 'G · Ground Floor · gần Highlands Coffee');
        expect(spot.needsCheck, isFalse);
      },
    );

    test('says a code that is gone is gone', () async {
      final source = StartPointRemoteDataSource(
        stub(404, {
          'success': false,
          'error': {
            'code': 'RESOURCE_NOT_FOUND',
            'message': 'This code is no longer in use',
            'details': {'code': 'START_POINT_NOT_FOUND'},
          },
        }),
      );

      await expectLater(
        source.resolve('K7Q2M9XP'),
        throwsA(
          isA<RouteException>().having(
            (e) => e.code,
            'code',
            'START_POINT_NOT_FOUND',
          ),
        ),
      );
    });

    test('a bad body is a server problem', () async {
      final source = StartPointRemoteDataSource(stub(200, {'success': true}));

      await expectLater(
        source.resolve('K7Q2M9XP'),
        throwsA(isA<ServerException>()),
      );
    });
  });

  group('QR scan page', () {
    Future<String?> run(
      WidgetTester tester, {
      ScannerBuilder? scanner,
      Future<void> Function()? act,
      Future<Uint8List?> Function()? pick,
      Future<String?> Function(Uint8List bytes)? read,
    }) async {
      String? popped;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async =>
                  popped = await Navigator.of(context).push<String>(
                    MaterialPageRoute(
                      builder: (_) => QrScanPage(
                        scannerBuilder: scanner,
                        pickImage: pick ?? () async => null,
                        readImage: read ?? (_) async => null,
                      ),
                    ),
                  ),
              child: const Text('quét'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('quét'));
      await tester.pumpAndSettle();
      await act?.call();
      await tester.pumpAndSettle();
      return popped;
    }

    testWidgets('hands back the code the camera reads', (tester) async {
      final code = await run(
        tester,
        scanner: _cameraThatReads('https://wayflo.site/s/K7Q2M9XP'),
      );

      expect(code, 'K7Q2M9XP');
    });

    testWidgets('a QR that is not ours is refused and the page stays', (
      tester,
    ) async {
      final code = await run(
        tester,
        scanner: _cameraThatReads('https://example.com/menu'),
      );

      expect(code, isNull);
      expect(
        find.text('Đây không phải mã QR điểm bắt đầu của WayFlo.'),
        findsOneWidget,
      );
      expect(find.byType(QrScanPage), findsOneWidget);
    });

    testWidgets('a code typed by hand is taken as written', (tester) async {
      final code = await run(
        tester,
        scanner: (context, onCode) => const ColoredBox(color: Colors.black),
        act: () async {
          await tester.tap(find.byKey(const ValueKey('qr-manual-open')));
          await tester.pumpAndSettle();
          await tester.enterText(
            find.byKey(const ValueKey('qr-code-input')),
            'k7q2-m9xp',
          );
          await tester.tap(find.byKey(const ValueKey('qr-code-submit')));
        },
      );

      expect(code, 'K7Q2M9XP');
    });

    Future<void> tapPicture(WidgetTester tester) =>
        tester.tap(find.byKey(const ValueKey('qr-from-picture')));
    Widget idle(BuildContext context, void Function(String) onCode) =>
        const ColoredBox(color: Colors.black);

    testWidgets('reads the code out of a picture', (tester) async {
      final code = await run(
        tester,
        scanner: idle,
        pick: () async => Uint8List.fromList([1, 2, 3]),
        read: (bytes) async => 'https://wayflo.site/s/K7Q2M9XP',
        act: () => tapPicture(tester),
      );

      expect(code, 'K7Q2M9XP');
    });

    testWidgets('a picture without a QR says so and the page stays', (
      tester,
    ) async {
      final code = await run(
        tester,
        scanner: idle,
        pick: () async => Uint8List.fromList([1, 2, 3]),
        read: (bytes) async => null,
        act: () => tapPicture(tester),
      );

      expect(code, isNull);
      expect(find.text('Không tìm thấy mã QR trong ảnh này.'), findsOneWidget);
      expect(find.byType(QrScanPage), findsOneWidget);
    });

    testWidgets('picking no picture changes nothing', (tester) async {
      var read = false;
      final code = await run(
        tester,
        scanner: idle,
        pick: () async => null,
        read: (bytes) async {
          read = true;
          return null;
        },
        act: () => tapPicture(tester),
      );

      expect(code, isNull);
      expect(read, isFalse);
      expect(find.byType(QrScanPage), findsOneWidget);
    });

    testWidgets('a short code typed by hand is refused', (tester) async {
      final code = await run(
        tester,
        scanner: (context, onCode) => const ColoredBox(color: Colors.black),
        act: () async {
          await tester.tap(find.byKey(const ValueKey('qr-manual-open')));
          await tester.pumpAndSettle();
          await tester.enterText(
            find.byKey(const ValueKey('qr-code-input')),
            'K7Q2',
          );
          await tester.tap(find.byKey(const ValueKey('qr-code-submit')));
        },
      );

      expect(code, isNull);
      expect(find.byType(QrScanPage), findsOneWidget);
    });
  });

  group('scanning to start a route', () {
    testWidgets(
      'directory QR opens setup with start and requires a destination',
      (tester) async {
        final routes = FakeRouteSource();
        await _open(
          tester,
          _page(
            map: FakeMapSource(),
            routes: routes,
            startPoints: _FakeStartPoints(spot: _spot()),
            scanner: _cameraThatReads('https://wayflo.site/s/K7Q2M9XP'),
          ),
        );
        await openIndoorDirectory(tester);
        await tester.tap(find.byTooltip('Quét QR điểm xuất phát'));
        await pumpIndoorTransition(tester);
        await tester.tap(find.text('Quét mã QR'));
        await pumpIndoorTransition(tester);
        expect(find.text('Thiết lập lộ trình'), findsOneWidget);
        expect(find.text('Sảnh chính cạnh thang cuốn'), findsOneWidget);
        expect(find.text('Chọn điểm đến để tiếp tục'), findsOneWidget);
        final setup = tester.widget<RouteSetupPage>(
          find.byType(RouteSetupPage),
        );
        expect(setup.controller.canSearch, isFalse);
        expect(await setup.controller.findRoute(), isFalse);
        expect(routes.asked, isEmpty);
        await tester.tap(find.text('Điểm đến'));
        await pumpIndoorTransition(tester);
        await tester.tap(find.text('Zara').last);
        await pumpIndoorTransition(tester);
        expect(setup.controller.canSearch, isTrue);
        await tester.tap(find.text('Xem lộ trình'));
        await pumpIndoorTransition(tester);
        expect(routes.asked.single.from, isA<PointEndpoint>());
        expect(routes.asked.single.to, isA<PoiEndpoint>());
      },
    );

    Future<void> toSetup(WidgetTester tester, Widget app) async {
      await _open(tester, app);
      await _openFromList(tester, 'Haidilao');
      await tester.tap(find.text('Chỉ đường'));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'the QR way to say where you are is open, and a scan starts the route there',
      (tester) async {
        final routes = FakeRouteSource();
        final points = _FakeStartPoints(spot: _spot());
        await toSetup(
          tester,
          _page(
            map: FakeMapSource(),
            routes: routes,
            startPoints: points,
            scanner: _cameraThatReads('https://wayflo.site/s/K7Q2M9XP'),
          ),
        );

        expect(find.text('Sắp có'), findsNothing);
        await tester.tap(find.text('Quét mã QR tại tòa nhà'));
        await tester.pumpAndSettle();

        expect(points.asked, ['K7Q2M9XP']);
        expect(find.text('Sảnh chính cạnh thang cuốn'), findsOneWidget);
        await tester.tap(find.text('Xem lộ trình'));
        await tester.pumpAndSettle();
        final from = routes.asked.single.from;
        expect(from, isA<PointEndpoint>());
        expect((from as PointEndpoint).floorId, 'f1');
        expect(from.x, 12.5);
        expect(from.y, 7.25);
        expect(routes.asked.single.to, isA<PoiEndpoint>());
      },
    );

    testWidgets('a code of another building does not start a route here', (
      tester,
    ) async {
      final routes = FakeRouteSource();
      await toSetup(
        tester,
        _page(
          map: FakeMapSource(),
          routes: routes,
          startPoints: _FakeStartPoints(spot: _spot(buildingId: 'other')),
          scanner: _cameraThatReads('K7Q2M9XP'),
        ),
      );

      await tester.tap(find.text('Quét mã QR tại tòa nhà'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Mã này thuộc Toà khác'), findsOneWidget);
      expect(routes.asked, isEmpty);
    });

    testWidgets('a code that is no longer in use says so and changes nothing', (
      tester,
    ) async {
      final routes = FakeRouteSource();
      await toSetup(
        tester,
        _page(
          map: FakeMapSource(),
          routes: routes,
          startPoints: _FakeStartPoints(
            failWith: const RouteException(
              'START_POINT_NOT_FOUND',
              'Mã QR này không còn dùng được. Hãy chọn một địa điểm gần bạn.',
            ),
          ),
          scanner: _cameraThatReads('K7Q2M9XP'),
        ),
      );

      await tester.tap(find.text('Quét mã QR tại tòa nhà'));
      await tester.pumpAndSettle();

      expect(find.textContaining('không còn dùng được'), findsOneWidget);
      expect(routes.asked, isEmpty);
    });
  });

  for (final wrongBuilding in [false, true]) {
    testWidgets(
      'relocalization preserves route until a valid same-building QR ($wrongBuilding)',
      (tester) async {
        final routes = FakeRouteSource();
        await _open(
          tester,
          _page(
            map: FakeMapSource(),
            routes: routes,
            startPoints: _FakeStartPoints(
              spot: _spot(
                buildingId: wrongBuilding ? 'other' : 'test-building',
              ),
            ),
            scanner: _cameraThatReads('K7Q2M9XP'),
            prepared: const PreparedRoute(
              destination: RouteDestination(
                poiId: 'Haidilao',
                name: 'Haidilao',
              ),
              start: StartPoint(endpoint: PoiEndpoint('Zara'), title: 'Zara'),
            ),
          ),
        );
        await tester.tap(find.text('Bắt đầu'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Xác định lại vị trí'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tiếp tục lộ trình'));
        await tester.pumpAndSettle();
        expect(routes.asked, hasLength(1));
        expect(find.byKey(const ValueKey('route-next-step')), findsOneWidget);
        await tester.tap(find.text('Xác định lại vị trí'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Quét mã QR'));
        await tester.pumpAndSettle();
        expect(routes.asked, hasLength(wrongBuilding ? 1 : 2));
        if (wrongBuilding) {
          expect(find.byKey(const ValueKey('route-next-step')), findsOneWidget);
        } else {
          expect(routes.asked.last.from, isA<PointEndpoint>());
          expect((routes.asked.last.from as PointEndpoint).x, 12.5);
          expect(find.text('Bắt đầu'), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  group('kiosks', () {
    test('a room can hold a kiosk, which names it', () {
      final space = MapSpace.fromJson({
        'spaceId': 's1',
        'engineKey': 'e1',
        'geometry': <String, Object>{},
        'kioskId': 'kk',
        'kioskName': 'Kiosk sảnh chính',
      }, 'f1');

      expect(space.hasKiosk, isTrue);
      expect(space.hasPoi, isFalse);
      expect(space.title, 'Kiosk sảnh chính');
      expect(roomColor(space), '#7dd3fc');
    });

    test('a room without one is as before', () {
      final space = MapSpace.fromJson({
        'spaceId': 's1',
        'engineKey': 'e:1',
        'geometry': <String, Object>{},
      }, 'f1');

      expect(space.hasKiosk, isFalse);
    });

    test('a route can start or end at a kiosk', () {
      expect(const KioskEndpoint('kk').toJson(), {'kioskId': 'kk'});
    });

    test('the note of a kiosk is kept only when there is one', () {
      expect(
        MapKiosk.fromJson({
          'kioskId': 'a',
          'name': 'A',
          'note': 'Đang bảo trì',
        }).note,
        'Đang bảo trì',
      );
      expect(
        MapKiosk.fromJson({'kioskId': 'a', 'name': 'A', 'note': null}).note,
        isNull,
      );
      expect(
        MapKiosk.fromJson({'kioskId': 'a', 'name': 'A', 'note': ' '}).note,
        isNull,
      );
    });

    testWidgets('the sheet shows the note and asks for directions', (
      tester,
    ) async {
      var asked = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                KioskSheet(
                  name: 'Kiosk sảnh chính',
                  floorTitle: 'Tầng 1',
                  note: 'Tạm ngưng phục vụ',
                  onClose: () {},
                  onDirections: () => asked++,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Kiosk sảnh chính'), findsOneWidget);
      expect(find.textContaining('Tạm ngưng phục vụ'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('kiosk-directions')));
      expect(asked, 1);
    });

    testWidgets('a working kiosk has no note', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                KioskSheet(
                  name: 'K',
                  floorTitle: '',
                  onClose: () {},
                  onDirections: () {},
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.byKey(const ValueKey('kiosk-note')), findsNothing);
    });

    testWidgets(
      'a kiosk is among the places of the map, opens its sheet, and the route goes to it',
      (tester) async {
        final routes = FakeRouteSource();
        await _open(
          tester,
          _page(map: _KioskMapSource(), routes: routes, catalog: FakePois()),
        );

        await tester.tap(find.byKey(const ValueKey('indoor-directory-open')));
        await pumpIndoorTransition(tester);
        await tester.drag(find.text('Địa điểm').first, const Offset(0, -400));
        await pumpIndoorTransition(tester);
        await tester.tap(find.byTooltip('Lọc theo danh mục'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(CheckedPopupMenuItem<String>, 'Tiện ích'),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('utility-group:KIOSK')).hitTestable(),
          100,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.tap(find.byKey(const ValueKey('utility-group:KIOSK')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('utility-floor:f1')));
        await tester.pumpAndSettle();
        final position = find.byKey(
          const ValueKey('utility-position:KIOSK:kk'),
        );
        await tester.ensureVisible(position);
        await tester.tap(position);
        await tester.pumpAndSettle();
        expect(find.textContaining('Đang bảo trì'), findsOneWidget);
        await tester.tap(find.text('Chỉ đường'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Chọn điểm bắt đầu'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Zara'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Xem lộ trình'));
        await tester.pumpAndSettle();

        final asked = routes.asked.single;
        expect(asked.to, isA<KioskEndpoint>());
        expect((asked.to as KioskEndpoint).kioskId, 'kk');
        expect(find.byKey(const ValueKey('kiosk-name')), findsNothing);
      },
    );
  });
}

String _json(Object body) => _encode(body);

String _encode(Object? value) {
  if (value == null) return 'null';
  if (value is String) return '"${value.replaceAll('"', r'\"')}"';
  if (value is num || value is bool) return '$value';
  if (value is Map) {
    return '{${value.entries.map((e) => '${_encode(e.key.toString())}:${_encode(e.value)}').join(',')}}';
  }
  if (value is List) return '[${value.map(_encode).join(',')}]';
  return _encode(value.toString());
}

class _Stub implements HttpClientAdapter {
  _Stub(this.answer);

  final ResponseBody Function(RequestOptions options) answer;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async => answer(options);

  @override
  void close({bool force = false}) {}
}
