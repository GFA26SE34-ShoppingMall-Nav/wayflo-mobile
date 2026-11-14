import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/location/device_location.dart';
import 'package:wayflo_mobile/core/location/device_location_service.dart';
import 'package:wayflo_mobile/core/location/goong_directions_service.dart';
import 'package:wayflo_mobile/core/location/location_request_result.dart';
import 'package:wayflo_mobile/core/storage/location_storage.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/core/widgets/map_flow_ui.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/home/presentation/pages/home_page.dart';

const _building = BuildingModel(
  id: 'mall',
  name: 'Wayflo Demo Mall',
  address: '',
  latitude: 10.01,
  longitude: 106.01,
);
const _gps = LatLng(10, 106);
const _mall = LatLng(10.01, 106.01);

class _Location extends DeviceLocationService {
  _Location() : super(LocationStorage(SharedPreferencesAsync()));
  @override
  Future<LocationRequestResult> getCurrentLocation({
    required bool requestPermission,
    bool forRouting = false,
    bool forMapCentering = false,
  }) async => const LocationRequestResult.success(
    DeviceLocation(latitude: 10, longitude: 106),
  );
}

RouteInfo _route(
  LatLng origin,
  LatLng destination, {
  String duration = '5 phút',
}) => RouteInfo(
  distanceText: '7,0 km',
  durationText: duration,
  distanceMeters: 7000,
  durationSeconds: 300,
  points: [origin, destination],
  steps: [
    OutdoorRouteStep(
      instruction: 'Đi thẳng đến điểm đến',
      maneuver: 'straight',
      points: [origin, destination],
      distanceMeters: 7000,
      durationSeconds: 300,
    ),
  ],
);

class _Request {
  _Request(this.origin, this.destination);
  final LatLng origin, destination;
  final result = Completer<RouteInfo?>();
}

class _Directions extends GoongDirectionsService {
  final requests = <_Request>[];
  @override
  Future<RouteInfo?> getDirections({
    required LatLng origin,
    required LatLng destination,
    String vehicle = 'car',
  }) {
    final request = _Request(origin, destination);
    requests.add(request);
    if (requests.length == 1) {
      request.result.complete(_route(origin, destination));
    }
    return request.result.future;
  }
}

Future<void> _mount(
  WidgetTester tester,
  _Directions directions, {
  double scale = 1,
  Stream<UserLocation>? updates,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(fontFamily: 'Geist'),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
          padding: const EdgeInsets.only(top: 24, bottom: 24),
        ),
        child: child!,
      ),
      home: RepaintBoundary(
        key: const ValueKey('route-render'),
        child: HomePage.buildingPreview(
          building: _building,
          startDirections: true,
          routeLocationService: _Location(),
          directionsService: directions,
          routeLocationUpdates: updates,
          mapBuilder: (_) => const ColoredBox(color: WayFloTokens.mapCanvas),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    for (final family in ['Ahem', 'Roboto']) {
      await (FontLoader(
        family,
      )..addFont(rootBundle.load('assets/fonts/Geist-Regular.ttf'))).load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    for (final font in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      // The local font assets supply Vietnamese glyphs in visual previews.
      final path = 'assets/fonts/Geist-$font.ttf';
      if (File(path).existsSync()) {
        await (FontLoader('Geist')..addFont(rootBundle.load(path))).load();
      }
    }
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    const channel = MethodChannel('flutter.baseflow.com/geolocator');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          channel,
          (call) async => call.method == 'isLocationServiceEnabled' ? false : 0,
        );
    final interceptor = InterceptorsWrapper(
      onRequest: (r, h) => h.resolve(
        Response(
          requestOptions: r,
          data: {
            'success': true,
            'data': {
              'items': [],
              'buildingIds': [],
              'poiIds': [],
              'recommendations': [],
            },
          },
        ),
      ),
    );
    AppDependencies.dioClient.dio.interceptors.insert(0, interceptor);
    addTearDown(() {
      AppDependencies.dioClient.dio.interceptors.remove(interceptor);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });
  });

  testWidgets('swap requests reverse endpoints and replaces route totals', (
    tester,
  ) async {
    final service = _Directions();
    await _mount(tester, service);
    expect(find.byType(AppBar), findsNothing);
    expect(find.byType(AppBackButton), findsOneWidget);
    expect(find.text('Lộ trình'), findsNothing);
    expect(find.text('Lộ trình ô tô'), findsNothing);
    expect(find.byTooltip('Xem toàn tuyến'), findsNothing);
    await tester.tap(find.byTooltip('Đổi điểm đi và điểm đến'));
    await tester.pump();
    final changed = service.requests.last;
    expect(changed.origin, _mall);
    expect(changed.destination, _gps);
    expect(find.text('5 phút'), findsNothing);
    expect(find.text('Bắt đầu'), findsNothing);
    changed.result.complete(_route(_mall, _gps, duration: '9 phút'));
    await tester.pumpAndSettle();
    expect(find.text('9 phút'), findsOneWidget);
    final editor = tester.widget<OutdoorRouteEndpointsCard>(
      find.byType(OutdoorRouteEndpointsCard),
    );
    expect(editor.origin, _building.name);
    expect(editor.destination, 'Vị trí của bạn');
    expect(find.text('Bắt đầu'), findsNothing);
    await tester.tap(find.text('Xem lộ trình'));
    await tester.pumpAndSettle();
    expect(find.text('Hướng dẫn đường đi'), findsOneWidget);
    expect(find.text('Đi thẳng đến điểm đến'), findsOneWidget);
    expect(find.text('${_building.name} → Vị trí của bạn'), findsOneWidget);
    expect(find.text('Dừng'), findsNothing);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(service.requests.length, 2);
    expect(editor.origin, _building.name);
    await tester.tap(find.byTooltip('Đổi điểm đi và điểm đến'));
    await tester.pump();
    service.requests.last.result.complete(_route(_gps, _mall));
    await tester.pumpAndSettle();
    expect(find.text('Bắt đầu'), findsOneWidget);
    await tester.tap(find.text('Bắt đầu'));
    await tester.pump();
    expect(find.text('Dừng'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('latest endpoint edit wins over a slower previous request', (
    tester,
  ) async {
    final service = _Directions();
    await _mount(tester, service);
    await tester.tap(find.byTooltip('Đổi điểm đi và điểm đến'));
    await tester.pump();
    await tester.tap(find.byTooltip('Đổi điểm đi và điểm đến'));
    await tester.pump();
    expect(service.requests.length, 3);
    final latest = service.requests[2];
    expect(latest.origin, _gps);
    expect(latest.destination, _mall);
    latest.result.complete(_route(_gps, _mall, duration: '12 phút'));
    await tester.pumpAndSettle();
    service.requests[1].result.complete(
      _route(_mall, _gps, duration: '99 phút'),
    );
    await tester.pumpAndSettle();
    expect(find.text('12 phút'), findsOneWidget);
    expect(find.text('99 phút'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'failed edit discards old route and retry keeps edited endpoints',
    (tester) async {
      final service = _Directions();
      await _mount(tester, service);
      await tester.tap(find.byTooltip('Đổi điểm đi và điểm đến'));
      await tester.pump();
      service.requests.last.result.complete(null);
      await tester.pumpAndSettle();
      expect(find.text('Bắt đầu'), findsNothing);
      expect(find.text('5 phút'), findsNothing);
      await tester.tap(find.text('Thử lại'));
      await tester.pump();
      final retry = service.requests.last;
      expect(retry.origin, _mall);
      expect(retry.destination, _gps);
      retry.result.complete(_route(_mall, _gps, duration: '11 phút'));
      await tester.pumpAndSettle();
      expect(find.text('11 phút'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('accurate off-route GPS fixes request and publish a new route', (
    tester,
  ) async {
    final service = _Directions();
    final updates = StreamController<UserLocation>();
    addTearDown(updates.close);
    await _mount(tester, service, updates: updates.stream);
    await tester.tap(find.text('Bắt đầu'));
    await tester.pump();
    final base = DateTime.now().subtract(const Duration(seconds: 8));
    const moved = LatLng(10.003, 106.0001);
    for (final seconds in [0, 2, 4]) {
      updates.add(
        UserLocation(
          position: moved,
          altitude: null,
          bearing: null,
          speed: null,
          horizontalAccuracy: 10,
          verticalAccuracy: null,
          timestamp: base.add(Duration(seconds: seconds)),
          heading: null,
        ),
      );
      await tester.pump();
    }
    expect(service.requests.length, 2);
    final reroute = service.requests.last;
    expect(reroute.origin, moved);
    expect(reroute.destination, _mall);
    reroute.result.complete(_route(moved, _mall, duration: '8 phút'));
    await tester.pump();
    expect(find.text('8 phút'), findsOneWidget);
    expect(find.text('Dừng'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('endpoint row opens real picker and rejects coincident points', (
    tester,
  ) async {
    final service = _Directions();
    await _mount(tester, service);
    await tester.tap(find.byTooltip('Đổi điểm đến'));
    await tester.pumpAndSettle();
    expect(find.text('Chọn điểm đến'), findsOneWidget);
    expect(find.text('Tìm tòa nhà'), findsOneWidget);
    await tester.tap(find.widgetWithText(ListTile, 'Vị trí của bạn'));
    await tester.pumpAndSettle();
    expect(
      find.text('Điểm đi và điểm đến quá gần nhau. Hãy chọn điểm khác.'),
      findsOneWidget,
    );
    expect(service.requests.length, 1);
    expect(find.text('Bắt đầu'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  for (final size in [
    const Size(320, 640),
    const Size(393, 852),
    const Size(740, 360),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('full route preview remains usable $size text=$scale', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await _mount(tester, _Directions(), scale: scale);
        expect(tester.takeException(), isNull);
        expect(find.text('Bắt đầu').hitTestable(), findsOneWidget);
        expect(
          find.byTooltip('Đổi điểm đi và điểm đến').hitTestable(),
          findsOneWidget,
        );
        expect(find.byType(AppBackButton).hitTestable(), findsOneWidget);
        expect(find.text('Lộ trình'), findsNothing);
        if (scale == 1) {
          expect(
            tester.getSize(find.byType(OutdoorRouteEndpointsCard)).height,
            lessThanOrEqualTo(90),
          );
        }
        if (const bool.fromEnvironment('OUTDOOR_ROUTE_PREVIEW') &&
            size.width == 393 &&
            scale == 1) {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('route-render')),
          );
          await tester.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final file = File('build/map-flow-preview/route-redesign.png');
            file.parent.createSync(recursive: true);
            file.writeAsBytesSync(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
