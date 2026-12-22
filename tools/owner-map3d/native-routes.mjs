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

// Vertical milestones have no walking slice. Keep the actual approach to
// the transfer highlighted, allowing for the GeoJSON coordinate round trip.
export function verticalStepApproach(lines, milestone) {
  if (!milestone) return [];
  let approach = [];
  let closest = 0.04;
  for (const line of lines) {
    if (line.length < 2) continue;
    const [x, y] = line.at(-1);
    const gap = Math.hypot(x - milestone[0], y - milestone[1]);
    if (gap >= closest) continue;
    approach = line;
    closest = gap;
  }
  return approach;
}

// Endpoint floors stay at full opacity in the overview.
export function routeOverviewFloors(legs, transitions = []) {
  const firstRide = transitions[0];
  const lastRide = transitions.at(-1);
  const start = firstRide?.afterLeg === -1 ? firstRide.fromFloorId : legs[0]?.floorId;
  const end = lastRide?.afterLeg === legs.length - 1 ? lastRide.toFloorId : legs.at(-1)?.floorId;
  return new Set([start, end].filter(Boolean));
}

export function dimmedRouteFloors(models, endpoints, legs) {
  const elevations = models.filter(model => endpoints.has(model.floorId)).map(model => model.elevation);
  const low = Math.min(...elevations);
  const high = Math.max(...elevations);
  const routed = new Set(legs.map(leg => leg.floorId));
  return new Set(models.filter(model => !endpoints.has(model.floorId) && (
    routed.has(model.floorId) || (model.elevation > low && model.elevation < high)
  )).map(model => model.floorId));
}
