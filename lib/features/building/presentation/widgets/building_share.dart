import 'package:flutter/services.dart';
import '../../data/models/building_model.dart';

abstract final class BuildingShare {
  static const _channel = MethodChannel('wayflo/place_share');
  static String text(BuildingModel building) {
    final location = building.hasCoordinates
        ? Uri.https('www.google.com', '/maps/search/', {
            'api': '1',
            'query': '${building.latitude},${building.longitude}',
          }).toString()
        : null;
    return [
      building.name,
      if (building.address.isNotEmpty) building.address,
      ?location,
    ].join('\n');
  }

  static Future<void> open(BuildingModel building) =>
      _channel.invokeMethod<void>('shareText', {
        'text': text(building),
        'title': building.name,
      });
}
