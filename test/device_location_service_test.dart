import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/core/location/device_location.dart';
import 'package:wayflo_mobile/core/location/device_location_service.dart';
import 'package:wayflo_mobile/core/location/location_request_result.dart';
import 'package:wayflo_mobile/core/storage/location_storage.dart';

class _DevicePlatform extends GeolocatorPlatform {
  LocationPermission permission = LocationPermission.whileInUse;
  bool enabled = true;
  LocationSettings? settings;
  Position? last;

  @override
  Future<Position?> getLastKnownPosition({
    bool forceLocationManager = false,
  }) async => last;

  @override
  Future<bool> isLocationServiceEnabled() async => enabled;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    settings = locationSettings;
    return Position(
      latitude: 10.8,
      longitude: 106.7,
      timestamp: DateTime.now(),
      accuracy: 20,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }
}

class _UnusedPreferences implements SharedPreferencesAsync {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnavailableCache extends LocationStorage {
  _UnavailableCache() : super(_UnusedPreferences());

  @override
  Future<void> save(DeviceLocation location) async => throw StateError('cache');
}

void main() {
  final original = GeolocatorPlatform.instance;
  late _DevicePlatform platform;
  late DeviceLocationService service;

  setUp(() {
    platform = _DevicePlatform();
    GeolocatorPlatform.instance = platform;
    service = DeviceLocationService(_UnavailableCache());
  });
  tearDown(() => GeolocatorPlatform.instance = original);

  test(
    'A device fix survives a cache write failure and requests high accuracy',
    () async {
      final result = await service.getCurrentLocation(
        requestPermission: false,
        forMapCentering: true,
      );
      expect(result.status, LocationRequestStatus.success);
      expect(result.location!.latitude, 10.8);
      expect(platform.settings!.accuracy, LocationAccuracy.high);
      expect(platform.settings!.timeLimit, const Duration(seconds: 5));
    },
  );

  test(
    'Permission can enable native location before a position is available',
    () async {
      expect(await service.hasLocationPermission(), isTrue);
      platform.permission = LocationPermission.deniedForever;
      expect(await service.hasLocationPermission(), isFalse);
    },
  );

  test('Disabled location is reported without requesting a fix', () async {
    platform.enabled = false;
    final result = await service.getCurrentLocation(requestPermission: false);
    expect(result.status, LocationRequestStatus.serviceDisabled);
    expect(platform.settings, isNull);
  });

  test(
    'Map recenter returns recent OS fix without waiting for a live GPS request',
    () async {
      platform.last = await platform.getCurrentPosition();
      platform.settings = null;
      final result = await service.getCurrentLocation(
        requestPermission: false,
        forMapCentering: true,
      );
      expect(result.status, LocationRequestStatus.success);
      expect(result.location!.latitude, 10.8);
      expect(platform.settings, isNull);
    },
  );

  test('Map cache validation rejects old or inaccurate coordinates', () {
    Position fix(
      DateTime time, {
      double accuracy = 20,
      double latitude = 10.8,
    }) => Position(
      latitude: latitude,
      longitude: 106.7,
      timestamp: time,
      accuracy: accuracy,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
    expect(DeviceLocationService.usableMapFix(fix(DateTime.now())), isTrue);
    expect(
      DeviceLocationService.usableMapFix(
        fix(DateTime.now().subtract(const Duration(minutes: 3))),
      ),
      isFalse,
    );
    expect(
      DeviceLocationService.usableMapFix(fix(DateTime.now(), accuracy: 1000)),
      isFalse,
    );
    expect(
      DeviceLocationService.usableMapFix(fix(DateTime.now(), latitude: 100)),
      isFalse,
    );
  });

  test(
    'Denied permission never reads a cached position or requests a live fix',
    () async {
      platform.permission = LocationPermission.deniedForever;
      final result = await service.getCurrentLocation(
        requestPermission: false,
        forMapCentering: true,
      );
      expect(result.status, LocationRequestStatus.permissionDeniedForever);
      expect(platform.settings, isNull);
    },
  );
}
