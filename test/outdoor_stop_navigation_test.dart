import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/location/device_location.dart';
import 'package:wayflo_mobile/core/location/device_location_service.dart';
import 'package:wayflo_mobile/core/location/goong_directions_service.dart';
import 'package:wayflo_mobile/core/location/location_request_result.dart';
import 'package:wayflo_mobile/core/storage/location_storage.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/home/presentation/pages/home_page.dart';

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

class _Directions extends GoongDirectionsService {
  @override
  Future<RouteInfo?> getDirections({
    required LatLng origin,
    required LatLng destination,
    String vehicle = 'car',
  }) async => RouteInfo(
    distanceText: '1 km',
    durationText: '5 phút',
    distanceMeters: 1000,
    durationSeconds: 300,
    points: [origin, destination],
  );
}

void main() {
  testWidgets(
    'stop from marker directions closes only route and returns to details',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      const channel = MethodChannel('flutter.baseflow.com/geolocator');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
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
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        );
      });
      const building = BuildingModel(
        id: 'b',
        name: 'Mall',
        address: '',
        latitude: 10.01,
        longitude: 106.01,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  child: const Text('Chi tiết từ marker'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => HomePage.buildingPreview(
                        building: building,
                        startDirections: true,
                        routeLocationService: _Location(),
                        directionsService: _Directions(),
                        mapBuilder: (_) => const SizedBox.expand(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Chi tiết từ marker'));
      await tester.pumpAndSettle();
      expect(find.text('Bắt đầu'), findsOneWidget);
      expect(find.text('Dừng'), findsNothing);
      final routeState = tester.state(find.byType(HomePage));
      await tester.tap(find.text('Bắt đầu'));
      await tester.pumpAndSettle();
      expect(find.text('Dừng'), findsOneWidget);
      await tester.tap(find.text('Dừng'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tiếp tục đi'));
      await tester.pumpAndSettle();
      expect(tester.state(find.byType(HomePage)), same(routeState));
      await tester.tap(find.text('Dừng'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Dừng chỉ đường'));
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsNothing);
      expect(find.text('Chi tiết từ marker').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
