import 'package:wayflo_mobile/core/location/device_location.dart';

enum LocationRequestStatus {
  success,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  unavailable,
}

class LocationRequestResult {
  const LocationRequestResult._(this.status, [this.location]);

  const LocationRequestResult.success(DeviceLocation location)
    : this._(LocationRequestStatus.success, location);

  const LocationRequestResult.serviceDisabled()
    : this._(LocationRequestStatus.serviceDisabled);

  const LocationRequestResult.permissionDenied()
    : this._(LocationRequestStatus.permissionDenied);

  const LocationRequestResult.permissionDeniedForever()
    : this._(LocationRequestStatus.permissionDeniedForever);

  const LocationRequestResult.unavailable()
    : this._(LocationRequestStatus.unavailable);

  final LocationRequestStatus status;
  final DeviceLocation? location;
}
