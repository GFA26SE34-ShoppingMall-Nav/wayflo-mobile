// The overview never implicitly chooses a POI floor.
export function floorPresentation(floorId, selectedFloorId) {
  return {
    showFloorLabel: false,
    showPois: selectedFloorId != null && floorId === selectedFloorId,
    dimmed: selectedFloorId != null && floorId !== selectedFloorId,
  };
}

// Single-point legs still count: they can mark a transfer or an endpoint.
export function overviewRouteFloors(visible, legs = []) {
  const visibleIds = new Set(visible.map(({ floorId }) => floorId));
  const routeFloors = new Set(legs
    .filter(({ floorId, points }) => points.length > 0 && visibleIds.has(floorId))
    .map(({ floorId }) => floorId));
  return routeFloors.size > 1 ? routeFloors : null;
}
