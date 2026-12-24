// Sample each quadratic corner before building the continuous route mesh.
// Points are already in scene metres. Keep corners that touch changing elevations
// sharp so stair and escalator segments still meet their original landings.
const maxCornerTrim = 0.8;
const cornerSamples = 12;
const epsilon = 0.001;

/**
 * @param {[number, number, number][]} source
 * @param {0 | 1 | 2} heightAxis
 * @param {(start: number[], corner: number[], end: number[]) => boolean} [canRound]
 * @param {[number, number]} [range] Inclusive indices in the deduplicated line.
 */
export function roundRouteCorners(source, heightAxis = 1, canRound, range) {
  const points = withoutRepeats(source);
  if (points.length < 3) return range ? points.slice(range[0], range[1] + 1) : points;
  const [from, to] = range ?? [0, points.length - 1];
  const rounded = from === 0 ? [points[0]] : [];
  for (let i = 1; i < points.length - 1; i++) {
    if (i < from || i > to) continue;
    const [previous, corner, next] = [points[i - 1], points[i], points[i + 1]];
    const incoming = corner.map((value, axis) => value - previous[axis]);
    const outgoing = next.map((value, axis) => value - corner[axis]);
    const before = Math.hypot(...incoming);
    const after = Math.hypot(...outgoing);
    const dot = incoming.reduce((sum, value, axis) => sum + value * outgoing[axis], 0);
    if (before <= epsilon || after <= epsilon ||
        Math.abs(incoming[heightAxis]) > epsilon || Math.abs(outgoing[heightAxis]) > epsilon ||
        Math.abs(dot) >= before * after * 0.999) {
      rounded.push(corner);
      continue;
    }
    const trim = Math.min(maxCornerTrim, before * 0.45, after * 0.45);
    const start = corner.map((value, axis) => value - trim * incoming[axis] / before);
    const end = corner.map((value, axis) => value + trim * outgoing[axis] / after);
    if (canRound && !canRound(start, corner, end)) {
      rounded.push(corner);
      continue;
    }
    for (let sample = 0; sample <= cornerSamples; sample++) {
      if ((i === from && sample < cornerSamples / 2) ||
          (i === to && sample > cornerSamples / 2)) continue;
      const t = sample / cornerSamples;
      const u = 1 - t;
      rounded.push(/** @type {[number, number, number]} */ (
        corner.map((value, axis) =>
          value - u * u * trim * incoming[axis] / before + t * t * trim * outgoing[axis] / after
        )
      ));
    }
  }
  if (to === points.length - 1) rounded.push(points[to]);
  return rounded;
}

function withoutRepeats(points) {
  return points.filter((point, index) =>
    index === 0 || point.some((value, axis) => value !== points[index - 1][axis])
  );
}

const floorWallBounds = new WeakMap();
const routeHeight = 0.95;

function wallBounds(model) {
  if (floorWallBounds.has(model)) return floorWallBounds.get(model);
  const bounds = [];
  const features = [...(model.structure?.solids?.features ?? []), ...(model.structure?.columns?.features ?? [])];
  for (const { geometry, properties } of features) {
    if ((properties?.z0M ?? 0) > routeHeight || (properties?.z1M ?? Infinity) < 0.9) continue;
    const polygons = geometry.type === "Polygon" ? [geometry.coordinates]
      : geometry.type === "MultiPolygon" ? geometry.coordinates : [];
    for (const [ring] of polygons) {
      if (!ring?.length) continue;
      let left = Infinity, bottom = Infinity, right = -Infinity, top = -Infinity;
      for (const [x, y] of ring) {
        left = Math.min(left, x);
        bottom = Math.min(bottom, y);
        right = Math.max(right, x);
        top = Math.max(top, y);
      }
      bounds.push([left, bottom, right, top]);
    }
  }
  floorWallBounds.set(model, bounds);
  return bounds;
}

// Keep display adjustments within the original path near walls and columns.
export function routeTriangleClear(model, start, corner, end) {
  const walls = wallBounds(model);
  const left = Math.min(start[0], corner[0], end[0]);
  const bottom = Math.min(start[1], corner[1], end[1]);
  const right = Math.max(start[0], corner[0], end[0]);
  const top = Math.max(start[1], corner[1], end[1]);
  return !walls.some(([wallLeft, wallBottom, wallRight, wallTop]) =>
    left <= wallRight && right >= wallLeft && bottom <= wallTop && top >= wallBottom
  );
}

// A quadratic stays inside the triangle of its three control points.
export function roundFloorRoute(points, model, range) {
  return roundRouteCorners(points.map(([x, y]) => [x, y, 0]), 2,
    (start, corner, end) => routeTriangleClear(model, start, corner, end), range).map(([x, y]) => [x, y]);
}

// Use the same corner samples as the base line. Consecutive steps meet at the
// midpoint of a rounded turn instead of ending at the old sharp vertex.
export function roundFloorStep(step, lines, model) {
  const points = withoutRepeats(step);
  if (points.length < 2) return points;
  let match;
  for (const line of lines) {
    const source = withoutRepeats(line);
    for (let from = 0; from + points.length <= source.length; from++) {
      if (!points.every(([x, y], i) => x === source[from + i][0] && y === source[from + i][1])) continue;
      if (match) return roundFloorRoute(step, model);
      match = { source, from };
    }
  }
  return match
    ? roundFloorRoute(match.source, model, [match.from, match.from + points.length - 1])
    : roundFloorRoute(step, model);
}
