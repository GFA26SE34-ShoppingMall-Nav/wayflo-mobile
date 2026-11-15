import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/core/location/device_location.dart';

class LocationStorage {
  LocationStorage(this._preferences);

  static const _latitudeKey = 'last_location_latitude';
  static const _longitudeKey = 'last_location_longitude';

  final SharedPreferencesAsync _preferences;

  Future<void> save(DeviceLocation location) async {
    await Future.wait([
      _preferences.setDouble(_latitudeKey, location.latitude),
      _preferences.setDouble(_longitudeKey, location.longitude),
    ]);
  }

  Future<DeviceLocation?> read() async {
    final values = await Future.wait([
      _preferences.getDouble(_latitudeKey),
      _preferences.getDouble(_longitudeKey),
    ]);
    final latitude = values[0];
    final longitude = values[1];

    if (latitude == null || longitude == null) return null;
    return DeviceLocation(latitude: latitude, longitude: longitude);
  }
}
