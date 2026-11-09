import polygonClipping, { type MultiPolygon, type Polygon, type Ring } from "polygon-clipping";
import type { Geometry, Space, Structure } from "@/lib/api/floor-maps";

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
