import polygonClipping, { type MultiPolygon, type Polygon, type Ring } from "polygon-clipping";
import type { Geometry, Space, Structure } from "@/lib/api/floor-maps";
import { orientedBox } from "./fixtures";

const walkways = new Set(["lobby", "corridor"]);
const polygonsOf = (geometry: Geometry): MultiPolygon => geometry.type === "Polygon" ? [geometry.coordinates as Polygon] : geometry.type === "MultiPolygon" ? geometry.coordinates as MultiPolygon : [];

function ringArea(ring: Ring) {
  if (!ring.length) return 0;
  const [x0, y0] = ring[0];
  return Math.abs(ring.reduce((sum, [x, y], index) => {
    const [nextX, nextY] = ring[(index + 1) % ring.length];
    return sum + (x - x0) * (nextY - y0) - (nextX - x0) * (y - y0);
  }, 0)) / 2;
}

const areaOf = (polygons: MultiPolygon) => polygons.reduce((sum, polygon) => sum + ringArea(polygon[0]) - polygon.slice(1).reduce((holes, ring) => holes + ringArea(ring), 0), 0);

/** Guard the sides of an escalator cutout and the closed end of a terminal landing. */
export function escalatorCutoutEdges(spaces: Space[], lowerSpaces: Space[] = []): [Ring[number], Ring[number]][] {
  const openings = spaces.filter(space => space.spaceType === "void" || space.spaceType === "atrium")
    .flatMap(space => polygonsOf(space.geometry));
  // A ramp may belong to the floor below, with only its opening on this floor.
  const escalators = [...spaces, ...lowerSpaces].filter(space => space.spaceType === "escalator")
    .flatMap(space => polygonsOf(space.geometry).flatMap(polygon => {
      const box = orientedBox(polygon[0]);
      return box ? [{ polygon, angle: box.angle, space }] : [];
    }));
  if (!escalators.length) return [];
  const edges: [Ring[number], Ring[number]][] = [];
  const seen = new Set<string>();
  for (const space of spaces.filter(space => walkways.has(space.spaceType ?? ""))) {
    for (const ring of polygonsOf(space.geometry).flatMap(polygon => polygon.slice(1))) {
      if (openings.some(opening => areaOf(polygonClipping.intersection([ring], opening)) > 0.01)) continue;
      const adjacent = escalators.filter(({ polygon }) => areaOf(polygonClipping.intersection([ring], polygon)) > 0.01);
      if (!adjacent.length) continue;
      const local = adjacent.filter(({ space }) => spaces.includes(space));
      // Only add end rails when the map identifies all local lanes as upper
      // landings. A continuing ramp or missing landing data keeps the ends open.
      const exits = local.length && local.every(({ space }) =>
        (space as Space & { landingAtTop?: boolean }).landingAtTop === true &&
        space.landing?.at?.slice(0, 2).every(Number.isFinite) && space.landing.at.length >= 2
      ) ? local.map(({ space }) => space.landing!.at) : [];
      const axis = local[0]?.angle;
      const along = ([x, y]: number[]) => x * Math.cos(axis ?? 0) + y * Math.sin(axis ?? 0);
      const extents = exits.length ? ring.map(along) : [];
      const min = Math.min(...extents), max = Math.max(...extents);
      const mid = (min + max) / 2;
      const exitSide = exits.length && exits.every(point => along(point) >= mid + (max - min) * 0.2) ? 1
        : exits.length && exits.every(point => along(point) <= mid - (max - min) * 0.2) ? -1 : 0;
      for (let i = 0; i < ring.length; i++) {
        const a = ring[i], b = ring[(i + 1) % ring.length];
        const dx = b[0] - a[0], dy = b[1] - a[1];
        const length = Math.hypot(dx, dy);
        const longSide = adjacent.some(({ angle }) =>
          Math.abs(dx * Math.cos(angle) + dy * Math.sin(angle)) >= length * 0.95);
        const closedEnd = exitSide !== 0 &&
          Math.abs(along(a) - along(b)) <= length * 0.32 &&
          [a, b].every(point => exitSide * (along(point) - mid) <= -(max - min) * 0.2);
        if (length < 0.05 || (!longSide && !closedEnd)) continue;
        const key = [a.join(","), b.join(",")].sort().join("|");
        if (seen.has(key)) continue;
        seen.add(key);
        edges.push([a, b]);
      }
    }
  }
  return edges;
}

function boundsOf(polygons: MultiPolygon) {
  const points = polygons.flatMap((polygon) => polygon[0]);
  return [Math.min(...points.map(([x]) => x)), Math.min(...points.map(([, y]) => y)), Math.max(...points.map(([x]) => x)), Math.max(...points.map(([, y]) => y))];
}
const overlaps = (a: number[], b: number[]) => a[0] <= b[2] && a[2] >= b[0] && a[1] <= b[3] && a[3] >= b[1];
type DisplayGeometry = { solids: Structure["solids"]["features"]; spaces: Space[] };
const displayCache = new WeakMap<Pick<Structure, "solids" | "columns">, { spaces: Space[]; result: DisplayGeometry }>();

/** Repeated chair/counter outlines can be digitized as many identical tiny rooms. Keep actual named/assigned rooms. */
function repeatedCadRooms(spaces: Space[], walkwayMask: MultiPolygon) {
  const groups = new Map<string, { space: Space; bounds: number[]; x: number; y: number; size: number }[]>();
  if (!walkwayMask.length) return { hidden: new Set<string>(), regions: [] as Polygon[] };
  for (const space of spaces) {
    if (space.spaceType !== "room" || space.name?.trim() || space.poiId || space.poiName) continue;
    if (space.category && !["room", "unknown", "unspecified"].includes(space.category)) continue;
    const polygons = polygonsOf(space.geometry);
    if (!polygons.length) continue;
    const area = areaOf(polygons), bounds = boundsOf(polygons);
    const width = bounds[2] - bounds[0], height = bounds[3] - bounds[1];
    if (area < 0.2 || area > 6 || Math.max(width, height) > 4) continue;
    if (areaOf(polygonClipping.intersection(polygons, walkwayMask)) < area * 0.95) continue;
    const key = [area, Math.min(width, height), Math.max(width, height)].map((value) => Math.round(value * 5)).join(":");
    groups.set(key, [...(groups.get(key) ?? []), { space, bounds, x: (bounds[0] + bounds[2]) / 2, y: (bounds[1] + bounds[3]) / 2, size: Math.max(width, height) }]);
  }
  const hidden = new Set<string>();
  const regions: Polygon[] = [];
  for (const group of groups.values()) {
    const remaining = new Set(group);
    while (remaining.size) {
      const first = remaining.values().next().value!;
      remaining.delete(first);
      const cluster = [first];
      for (let index = 0; index < cluster.length; index++) {
        for (const other of remaining) {
          if (Math.hypot(other.x - cluster[index].x, other.y - cluster[index].y) <= Math.max(other.size, cluster[index].size) * 3) {
            remaining.delete(other); cluster.push(other);
          }
        }
      }
      if (cluster.length < 6) continue;
      const spanX = Math.max(...cluster.map((entry) => entry.x)) - Math.min(...cluster.map((entry) => entry.x));
      const spanY = Math.max(...cluster.map((entry) => entry.y)) - Math.min(...cluster.map((entry) => entry.y));
      if (spanX < first.size * 1.5 || spanY < first.size * 1.5) continue;
      cluster.forEach(({ space }) => hidden.add(space.spaceId));
      // Open outer rows do not become rooms at all. Include their frame and one missing outer grid lane;
      // true room/connector polygons are subtracted from this display mask below.
      const padding = Math.max(...cluster.map((entry) => entry.size)) * 2.2;
      const x0 = Math.min(...cluster.map((entry) => entry.bounds[0])) - padding, y0 = Math.min(...cluster.map((entry) => entry.bounds[1])) - padding;
      const x1 = Math.max(...cluster.map((entry) => entry.bounds[2])) + padding, y1 = Math.max(...cluster.map((entry) => entry.bounds[3])) + padding;
      regions.push([[[x0, y0], [x1, y0], [x1, y1], [x0, y1], [x0, y0]]]);
    }
  }
  return { hidden, regions };
}

/** Display-only cleanup: CAD furniture/columns may also be embedded in masonry solids and lobby cutouts.
 * Preserve named rooms, connectors, voids and large cutouts; never alter the API/routing geometry. */
export function interiorDisplayGeometry(structure: Pick<Structure, "solids" | "columns">, spaces: Space[]): DisplayGeometry {
  const cached = displayCache.get(structure);
  if (cached?.spaces === spaces) return cached.result;
  const walkwayPolygons = spaces.filter((space) => walkways.has(space.spaceType ?? "")).flatMap((space) => polygonsOf(space.geometry).map((polygon): Polygon => [polygon[0]]));
  const walkwayMask = walkwayPolygons.length ? polygonClipping.union(walkwayPolygons[0], ...walkwayPolygons.slice(1)) : [];
  const repeated = repeatedCadRooms(spaces, walkwayMask);
  const falseRooms = repeated.hidden;
  // A few neighboring cells may have been merged into a larger false room in the same repeated grid.
  for (const space of spaces) {
    if (space.spaceType !== "room" || space.name?.trim() || space.poiId || space.poiName) continue;
    const polygons = polygonsOf(space.geometry), area = areaOf(polygons);
    if (area > 0 && repeated.regions.some((region) => areaOf(polygonClipping.intersection(polygons, [region])) > area * 0.98)) falseRooms.add(space.spaceId);
  }
  // Unassigned CAD faces inside an escalator atrium are openings, not floor slabs.
  const escalators = spaces.filter((space) => space.spaceType === "escalator").flatMap((space) => polygonsOf(space.geometry));
  const atriums = spaces.filter((space) => walkways.has(space.spaceType ?? "")).flatMap((space) => polygonsOf(space.geometry)).flatMap((polygon) => polygon.slice(1)).filter((hole) => ringArea(hole) > 50 && escalators.length && areaOf(polygonClipping.intersection([[hole]], escalators)) > 1).map((hole): Polygon => [hole]);
  for (const space of spaces) {
    if (space.spaceType !== "unknown" || space.poiId || space.name) continue;
    const polygons = polygonsOf(space.geometry);
    const area = areaOf(polygons);
    if (area > 0 && atriums.some((atrium) => areaOf(polygonClipping.intersection(polygons, [atrium])) > area * 0.98)) falseRooms.add(space.spaceId);
  }
  const protectedPolygons = spaces.filter((space) => !falseRooms.has(space.spaceId) && !walkways.has(space.spaceType ?? "") && space.spaceType !== "column").flatMap((space) => polygonsOf(space.geometry));
  const protectedMask = protectedPolygons.length ? polygonClipping.union(protectedPolygons[0], ...protectedPolygons.slice(1)) : [];
  const masks = [...structure.columns.features.flatMap((column) => polygonsOf(column.geometry)), ...spaces.filter((space) => space.spaceType === "column").flatMap((space) => polygonsOf(space.geometry))];
  // CAD chairs/furniture can be misclassified as short masonry walls, with no corresponding column or floor hole.
  const freestanding = new Set<DisplayGeometry["solids"][number]>();
  for (const feature of structure.solids.features) {
    if (feature.properties.material === "glass") continue;
    const polygons = polygonsOf(feature.geometry);
    if (!polygons.length || !walkwayMask.length) continue;
    const bounds = boundsOf(polygons);
    if (Math.max(bounds[2] - bounds[0], bounds[3] - bounds[1]) > 4) continue;
    const area = areaOf(polygons);
    if (area <= 0 || areaOf(polygonClipping.intersection(polygons, walkwayMask)) < area * 0.98) continue;
    if (protectedMask.length && areaOf(polygonClipping.intersection(polygons, protectedMask)) > area * 0.01) continue;
    // Avoid removing door jambs or wall ends immediately alongside a real room boundary.
    const nearRoom = protectedPolygons.some((polygon) => polygon.some((ring) => ring.some(([x, y], index) => {
      const [bx, by] = ring[(index + 1) % ring.length];
      if (!overlaps(bounds, [Math.min(x, bx) - 0.25, Math.min(y, by) - 0.25, Math.max(x, bx) + 0.25, Math.max(y, by) + 0.25])) return false;
      const px = (bounds[0] + bounds[2]) / 2, py = (bounds[1] + bounds[3]) / 2;
      const dx = bx - x, dy = by - y;
      const t = Math.max(0, Math.min(1, ((px - x) * dx + (py - y) * dy) / (dx * dx + dy * dy || 1)));
      return Math.hypot(px - x - t * dx, py - y - t * dy) < 0.4;
    })));
    if (!nearRoom) { freestanding.add(feature); masks.push(...polygons); }
  }
  const displaySpaces = spaces.filter((space) => !falseRooms.has(space.spaceId)).map((space) => {
    if (!walkways.has(space.spaceType ?? "")) return space;
    const polygons = polygonsOf(space.geometry).map((polygon): Polygon => [polygon[0], ...polygon.slice(1).filter((hole) => {
      const area = ringArea(hole);
      const bounds = boundsOf([[hole]]);
      // Small isolated cutouts are CAD obstacles; protect room-sized areas even if semantic data is incomplete.
      const insideRepeatedCluster = area > 0 && repeated.regions.some((region) => areaOf(polygonClipping.intersection([[hole]], [region])) > area * 0.98);
      const width = bounds[2] - bounds[0], height = bounds[3] - bounds[1];
      // A row of small CAD pads can be connected by a hairline slit and become one long hole.
      // Unlike a genuine partition cutout, its ring has many steps and occupies little of its bounding box.
      const repeatedPads = hole.length >= 20 && Math.min(width, height) <= 1 && Math.max(width, height) > 4 && area < width * height * 0.65;
      if (area <= 0 || (!insideRepeatedCluster && !repeatedPads && (area > 36 || Math.max(width, height) > 4))) return true;
      if (protectedMask.length && areaOf(polygonClipping.intersection([[hole]], protectedMask)) > area * 0.05) return true;
      masks.push([hole]);
      return false;
    })]);
    const geometry: Geometry = space.geometry.type === "Polygon" ? { type: "Polygon", coordinates: polygons[0] } : { type: "MultiPolygon", coordinates: polygons };
    return { ...space, geometry };
  });
  if (!masks.length && !repeated.regions.length) {
    const result = { solids: structure.solids.features, spaces: displaySpaces };
    displayCache.set(structure, { spaces, result });
    return result;
  }
  const indexedMasks = masks.map((polygon) => ({ polygon, bounds: boundsOf([polygon]) }));
  const clusterMasks = repeated.regions.flatMap((region) => protectedMask.length ? polygonClipping.difference([region], protectedMask) : [region]).map((polygon) => ({ polygon, bounds: boundsOf([polygon]) }));
  const solids = structure.solids.features.flatMap((feature) => {
    if (freestanding.has(feature)) return [];
    const polygons = polygonsOf(feature.geometry);
    if (!polygons.length) return [feature];
    const bounds = boundsOf(polygons);
    const nearby = indexedMasks.filter((mask) => overlaps(bounds, mask.bounds)).map((mask) => mask.polygon);
    const clusters = clusterMasks.filter((mask) => overlaps(bounds, mask.bounds));
    // A single CAD solid may contain both shop walls and disconnected furniture. Clip the cluster locally,
    // rather than retaining all of that feature because another part touches a real room.
    nearby.push(...clusters.map((mask) => mask.polygon));
    if (!nearby.length) return [feature];
    const difference = polygonClipping.difference(polygons, polygonClipping.union(nearby[0], ...nearby.slice(1)));
    if (!difference.length || areaOf(difference) < 0.0001) return [];
    return [{ ...feature, geometry: { type: "MultiPolygon" as const, coordinates: difference } }];
  });
  const result = { solids, spaces: displaySpaces };
  displayCache.set(structure, { spaces, result });
  return result;
}
