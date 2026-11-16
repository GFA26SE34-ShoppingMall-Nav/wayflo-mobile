// The overview never implicitly chooses a POI floor.
export function floorPresentation(floorId, selectedFloorId) {
  return {
    showFloorLabel: false,
    showPois: selectedFloorId != null && floorId === selectedFloorId,
    dimmed: selectedFloorId != null && floorId !== selectedFloorId,
  };
}
