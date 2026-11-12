import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';

/// A current-location destination is a snapshot, not a moving GPS target.
class OutdoorRouteEndpoint {
  const OutdoorRouteEndpoint({
    required this.label,
    required this.position,
    this.isCurrentLocation = false,
    this.building,
  });

  factory OutdoorRouteEndpoint.current(LatLng position) => OutdoorRouteEndpoint(
    label: 'Vị trí của bạn',
    position: position,
    isCurrentLocation: true,
  );

  factory OutdoorRouteEndpoint.fromBuilding(BuildingModel building) =>
      OutdoorRouteEndpoint(
        label: building.name,
        position: LatLng(building.latitude!, building.longitude!),
        building: building,
      );

  final String label;
  final LatLng position;
  final bool isCurrentLocation;
  final BuildingModel? building;
}
