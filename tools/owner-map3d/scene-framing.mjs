import { Vector3 } from 'three';

// Mobile floor spacing. Route and model coordinates
// share this presentation scale while the original floor elevations stay intact.
export const BUILDING_SPREAD = 2.8;

export function sceneFrame(models, spread = 1) {
  const factor = Math.max(spread, 1);
  const boxes = models.length ? models : [{ bounds: [0, 0, 10, 10], elevation: 0 }];
  const minX = Math.min(...boxes.map((m) => m.bounds[0]));
  const minY = Math.min(...boxes.map((m) => m.bounds[1]));
  const maxX = Math.max(...boxes.map((m) => m.bounds[2]));
  const maxY = Math.max(...boxes.map((m) => m.bounds[3]));
  // A single upper floor must be centred at its own elevation, not at ground.
  const bottom = Math.min(...boxes.map((m) => m.elevation)) * factor - 0.85;
  const topY = Math.max(...boxes.map((m) => m.elevation)) * factor + 3;
  return { minX, minY, maxX, maxY, bottom, topY,
    cx: (minX + maxX) / 2, cy: (minY + maxY) / 2,
    midY: (bottom + topY) / 2,
    reach: Math.max(maxX - minX, maxY - minY, 10) };
}

// A route over several floors is seen from low on the side: from the usual
// steep view the floor above covers the route below it. Degrees above the
// horizon; the orbit still lets the visitor look down from higher.
export const routeOverviewElevation = 20;
const sideways = Math.hypot(0.62, 0.92);

export function cameraPose(frame, aspect, fov = 42, flat = false) {
  const target = new Vector3(frame.cx, frame.midY, -frame.cy);
  const singleFloor = frame.topY - frame.bottom < 5;
  const lift = frame.routeFloors > 1
    ? Math.tan(routeOverviewElevation * Math.PI / 180) * sideways
    : 0.72 + (frame.topY - frame.midY) / frame.reach;
  const direction = (flat ? new Vector3(0, 1, 0.001) : new Vector3(0.62, lift, 0.92)).normalize();
  const right = new Vector3(0, 1, 0).cross(direction).normalize();
  const up = direction.clone().cross(right).normalize();
  const tanY = Math.tan(fov * Math.PI / 360) * (singleFloor && !flat ? .94 : .90);
  const tanX = tanY * Math.max(aspect, 0.15) * .94;
  let distance = 10;
  for (const x of [frame.minX, frame.maxX]) {
    for (const y of [frame.bottom, frame.topY]) {
      for (const z of [-frame.maxY, -frame.minY]) {
        const offset = new Vector3(x, y, z).sub(target);
        distance = Math.max(distance, offset.dot(direction) + Math.max(
          Math.abs(offset.dot(right)) / tanX, Math.abs(offset.dot(up)) / tanY,
        ));
      }
    }
  }
  return { target: target.toArray(), position: target.addScaledVector(direction, distance).toArray() };
}

// Fit the actual route, including transfer elevations, rather than the building footprint.
export function routeFrame(models, routes, spread = 1) {
  const segments = models.flatMap(model => {
    const points = (routes?.[model.floorId] ?? []).flat().filter(point =>
      point.length >= 2 && Number.isFinite(point[0]) && Number.isFinite(point[1]));
    if (!points.length) return [];
    const xs = points.map(point => point[0]), ys = points.map(point => point[1]);
    const padding = 4;
    return [{ elevation: model.elevation, bounds: [
      Math.min(...xs) - padding, Math.min(...ys) - padding,
      Math.max(...xs) + padding, Math.max(...ys) + padding,
    ] }];
  });
  if (!segments.length) return null;
  return { ...sceneFrame(segments, spread), routeFloors: new Set(segments.map(segment => segment.elevation)).size };
}
