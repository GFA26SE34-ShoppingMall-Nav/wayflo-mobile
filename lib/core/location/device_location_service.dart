import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:wayflo_mobile/core/location/device_location.dart';
import 'package:wayflo_mobile/core/location/location_request_result.dart';
import 'package:wayflo_mobile/core/storage/location_storage.dart';

class DeviceLocationService {
  const DeviceLocationService(this._storage);

  final LocationStorage _storage;

  Future<DeviceLocation?> readLastLocation() => _storage.read();

  Future<LocationRequestResult> getCurrentLocation({
    required bool requestPermission,
  }) async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return const LocationRequestResult.serviceDisabled();
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied && requestPermission) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      return const LocationRequestResult.permissionDeniedForever();
    }
    if (permission == LocationPermission.denied) {
      return const LocationRequestResult.permissionDenied();
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      final location = DeviceLocation(
        latitude: position.latitude,
        longitude: position.longitude,
      );
      await _storage.save(location);
      return LocationRequestResult.success(location);
    } on TimeoutException {
      final lastPosition = await Geolocator.getLastKnownPosition();
      if (lastPosition == null) {
        return const LocationRequestResult.unavailable();
      }
      final location = DeviceLocation(
        latitude: lastPosition.latitude,
        longitude: lastPosition.longitude,
      );
      await _storage.save(location);
      return LocationRequestResult.success(location);
    } on Object {
      return const LocationRequestResult.unavailable();
    }
  }

  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  Future<bool> openAppSettings() => Geolocator.openAppSettings();
}
