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
    bool forRouting = false,
    bool forMapCentering = false,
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
      final requestedAt = DateTime.now();
      final position = forRouting
          ? await freshRoutingPosition(
              Geolocator.getPositionStream(
                locationSettings: const LocationSettings(
                  accuracy: LocationAccuracy.high,
                  distanceFilter: 0,
                ),
              ),
              requestedAt: requestedAt,
            )
          : await Geolocator.getCurrentPosition(
              locationSettings: LocationSettings(
                // A balanced fix is quicker for visually recentering the map.
                // Directions still use the strict fresh/high-accuracy path.
                accuracy: forMapCentering
                    ? LocationAccuracy.medium
                    : LocationAccuracy.high,
                timeLimit: forMapCentering
                    ? const Duration(seconds: 8)
                    : const Duration(seconds: 15),
              ),
            );
      final location = DeviceLocation(
        latitude: position.latitude,
        longitude: position.longitude,
      );
      await _storage.save(location);
      return LocationRequestResult.success(location);
    } on TimeoutException {
      if (forRouting || forMapCentering) {
        return const LocationRequestResult.unavailable();
      }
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

  /// Ignore cached fixes and wait for a new, sufficiently accurate GPS update.
  /// Filtering before timeout enforces a total deadline even for poor fixes.
  /// first cancels the subscription after success or a timeout error.
  static Future<Position> freshRoutingPosition(
    Stream<Position> positions, {
    required DateTime requestedAt,
    Duration timeout = const Duration(seconds: 15),
  }) => positions
      .where((position) {
        final age = DateTime.now().difference(position.timestamp);
        return !position.timestamp.isBefore(requestedAt) &&
            !age.isNegative &&
            age <= const Duration(seconds: 10) &&
            position.accuracy.isFinite &&
            position.accuracy > 0 &&
            position.accuracy <= 50 &&
            position.latitude.isFinite &&
            position.latitude.abs() <= 90 &&
            position.longitude.isFinite &&
            position.longitude.abs() <= 180;
      })
      .timeout(timeout)
      .first;

  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  Future<bool> openAppSettings() => Geolocator.openAppSettings();
}
