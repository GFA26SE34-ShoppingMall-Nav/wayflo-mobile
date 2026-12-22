// Walls and room roofs of one floor as seen by the milestone camera. While
// guiding, the scene draws walls, columns and the roof capping each shop at
// their full height (RealismRig), so a camera set "behind" a visitor standing
// in a shop's doorway looks down on that shop's roof. Glass is see-through and
// never hides the visitor.

const defaultTop = 3;
// WebBuildingView3D caps rooms with blockOf([space], 0.12, SOLID_TOP = 3.2).
const roofLow = 3.2;
const roofHigh = 3.32;
const sampleStep = 0.2;
// Roofs are 0.12 m thick: a steep sight line must not step over them.
const heightStep = 0.05;
// The visitor often stands in a doorway: the jambs right beside them must not
// count as hiding them.
const nearGoal = 0.35;

function ringsOf(geometry) {
  if (geometry?.type === "Polygon") return [geometry.coordinates];
  if (geometry?.type === "MultiPolygon") return geometry.coordinates;
  return [];
}

function inside(rings, x, y) {
  let hit = false;
  for (const ring of rings) {
    for (let i = 0, j = ring.length - 1; i < ring.length; j = i++) {
      const [xi, yi] = ring[i];
      const [xj, yj] = ring[j];
      if ((yi > y) !== (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) hit = !hit;
    }
  }
  return hit;
}

/**
 * Opaque wall and column bodies of a floor and the roofs of its rooms, in plan
 * metres, with their heights above that floor.
 * @param {{ structure?: { solids?: { features?: any[] }, columns?: { features?: any[] } } } | undefined} model
 * @param {{ geometry?: any }[]} [roofed] rooms the scene caps with a roof
 */
export function floorOccluders(model, roofed = []) {
  const features = [
    ...(model?.structure?.solids?.features ?? []),
    ...(model?.structure?.columns?.features ?? []),
    ...roofed.map((space) => ({ geometry: space.geometry, properties: { z0M: roofLow, z1M: roofHigh } })),
  ];
  const occluders = [];
  for (const { geometry, properties } of features) {
    if (properties?.material === "glass") continue;
    for (const rings of ringsOf(geometry)) {
      if (!rings[0]?.length) continue;
      let left = Infinity, bottom = Infinity, right = -Infinity, top = -Infinity;
      for (const [x, y] of rings[0]) {
        left = Math.min(left, x);
        bottom = Math.min(bottom, y);
        right = Math.max(right, x);
        top = Math.max(top, y);
      }
      occluders.push({
        rings, left, bottom, right, top,
        low: properties?.z0M ?? 0,
        high: properties?.z1M ?? defaultTop,
      });
    }
  }
  return occluders;
}

/**
 * Whether a wall stands between two scene points (x east, y up, z = -plan y).
 * @param {ReturnType<typeof floorOccluders>} occluders
 * @param {number} elevation scene height of the floor
 * @param {{x:number,y:number,z:number}} from
 * @param {{x:number,y:number,z:number}} to
 */
export function sightBlocked(occluders, elevation, from, to) {
  const dx = to.x - from.x, dy = to.y - from.y, dz = to.z - from.z;
  const span = Math.hypot(dx, dz);
  const length = Math.hypot(dx, dy, dz);
  if (length <= nearGoal) return false;
  const end = 1 - nearGoal / length;
  const minX = Math.min(from.x, to.x), maxX = Math.max(from.x, to.x);
  const minY = Math.min(-from.z, -to.z), maxY = Math.max(-from.z, -to.z);
  const near = occluders.filter((o) =>
    o.right >= minX && o.left <= maxX && o.top >= minY && o.bottom <= maxY);
  if (!near.length) return false;
  const steps = Math.max(2, Math.ceil(span / sampleStep), Math.ceil(Math.abs(dy) / heightStep));
  for (let i = 1; i < steps; i++) {
    const t = i / steps;
    if (t >= end) break;
    const x = from.x + dx * t;
    const y = -(from.z + dz * t);
    const height = from.y + dy * t - elevation;
    for (const o of near) {
      if (height < o.low || height > o.high) continue;
      if (x < o.left || x > o.right || y < o.bottom || y > o.top) continue;
      if (inside(o.rings, x, y)) return true;
    }
  }
  return false;
}
