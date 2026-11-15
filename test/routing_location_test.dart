import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:wayflo_mobile/core/location/device_location_service.dart';

Position fix(DateTime timestamp, {double accuracy = 20}) => Position(
  latitude: 10.8,
  longitude: 106.7,
  timestamp: timestamp,
  accuracy: accuracy,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

void main() {
  test(
    'Rejects old and inaccurate fixes and cancels after a new accurate fix',
    () async {
      final now = DateTime.now();
      var cancelled = false;
      final stream = StreamController<Position>(
        onCancel: () => cancelled = true,
      );
      final result = DeviceLocationService.freshRoutingPosition(
        stream.stream,
        requestedAt: now,
      );
      stream.add(fix(now.subtract(const Duration(minutes: 5))));
      stream.add(fix(now, accuracy: 500));
      stream.add(fix(now, accuracy: double.nan));
      stream.add(fix(now));
      expect((await result).accuracy, 20);
      expect(cancelled, isTrue);
      await stream.close();
    },
  );

  test(
    'No accurate fix times out and cancels GPS instead of using fallback',
    () async {
      final now = DateTime.now();
      var cancelled = false;
      final stream = StreamController<Position>(
        onCancel: () => cancelled = true,
      );
      final result = DeviceLocationService.freshRoutingPosition(
        stream.stream,
        requestedAt: now,
        timeout: const Duration(milliseconds: 30),
      );
      stream.add(fix(now, accuracy: 200));
      await expectLater(result, throwsA(isA<TimeoutException>()));
      expect(cancelled, isTrue);
      await stream.close();
    },
  );
}
