// Floor overview uses every backend leg; single-floor guidance stays isolated.
export function nativeRoutes(selectedFloorId, features = [], legs = []) {
  const result = {};
  if (selectedFloorId) {
    const lines = features.filter((r) => r.kind === 'line').map((r) => r.points);
    if (lines.length) result[selectedFloorId] = lines;
  } else {
    for (const leg of legs) {
      if (leg.points.length > 1) (result[leg.floorId] ??= []).push(leg.points);
    }
  }
  return result;
}
