import type { ElevatorLevel } from "./elevator-model";
import { escalatorEntrance } from "./escalator-ride.mjs";

type Point = [number, number];
type Leg = { floorId: string; points: Point[] };
type Stop = { connectorId: string; floorId: string; spaceId: string | null; point: Point };
type Transfer = { type: string; afterLeg: number; fromFloorId: string; toFloorId: string };
type Approach = { floorId: string; stop: Point; entrance: Point };

const stopTolerance = 0.07; // Route features round-trip through GeoJSON.
const sameStop = (a: Point, b: Point) => Math.hypot(a[0] - b[0], a[1] - b[1]) <= stopTolerance;

function doorOutside(level: ElevatorLevel, stop: Stop): Point | undefined {
  const shafts = new Map(level.spaces.filter(space => space.spaceType === "lift_shaft")
    .map(space => [space.spaceId, space]));
  const candidates = (level.structure?.openings?.features ?? []).flatMap(({ geometry, properties }) => {
    const { spaceAId, spaceBId } = properties;
    const shaft = shafts.get(spaceAId ?? "") ?? shafts.get(spaceBId ?? "");
    if (!shaft || geometry.type !== "LineString" || geometry.coordinates.length < 2) return [];
    const other = spaceAId === shaft.spaceId ? spaceBId : spaceAId;
    if (stop.spaceId && other && stop.spaceId !== shaft.spaceId && stop.spaceId !== other) return [];

    const [ax, ay] = geometry.coordinates[0], [bx, by] = geometry.coordinates.at(-1)!;
    const width = Math.hypot(bx - ax, by - ay);
    if (width < 0.4) return [];
    const x = (ax + bx) / 2, y = (ay + by) / 2;
    let nx = -(by - ay) / width, ny = (bx - ax) / width;
    if ((shaft.anchorX - x) * nx + (shaft.anchorY - y) * ny > 0) { nx = -nx; ny = -ny; }
    const depth = (stop.point[0] - x) * nx + (stop.point[1] - y) * ny;
    const distance = Math.hypot(stop.point[0] - x, stop.point[1] - y);
    // The line ends on the hallway side. Keep the API line when the stop is
    // already at the threshold or inside, or when no nearby door matches.
    if (depth <= 0.15 || distance > 2.5) return [];
    const door: Point = [x + 0.12 * nx, y + 0.12 * ny];
    return [{ door, distance }];
  }).sort((a, b) => a.distance - b.distance);
  if (candidates.length > 1 && candidates[1].distance - candidates[0].distance < 0.15) return;
  return candidates[0]?.door;
}

/** Connect the departure stop to the published boarding point. */
export function connectorApproaches(levels: ElevatorLevel[], legs: Leg[], transfers: Transfer[], stops: Stop[]): Approach[] {
  return transfers.flatMap(t => {
    const before = legs[t.afterLeg], after = legs[t.afterLeg + 1];
    const start = before?.points.at(-1), end = after?.points[0];
    if (!start || !end || before.floorId !== t.fromFloorId || after.floorId !== t.toFloorId) return [];
    const level = levels.find(item => item.floorId === t.fromFloorId);
    if (!level) return [];
    if (t.type.toLowerCase() === "escalator") {
      const exit = levels.find(item => item.floorId === t.toFloorId);
      const entrance = exit && escalatorEntrance(level.spaces, start, exit.spaces, end);
      return entrance && !sameStop(start, entrance) ? [{ floorId: t.fromFloorId, stop: start, entrance }] : [];
    }
    if (!/^(elevator|lift)$/i.test(t.type)) return [];
    const starts = stops.filter(stop => stop.floorId === t.fromFloorId && sameStop(stop.point, start));
    const ends = stops.filter(stop => stop.floorId === t.toFloorId && sameStop(stop.point, end));
    const matched = starts.filter(from => ends.filter(to => to.connectorId === from.connectorId).length === 1);
    if (matched.length !== 1) return [];
    const entrance = doorOutside(level, matched[0]);
    return entrance ? [{ floorId: t.fromFloorId, stop: start, entrance }] : [];
  });
}

export function connectorEntranceAt(at: Point | undefined, floorId: string | undefined, approaches: Approach[]) {
  return at ? approaches.find(approach => approach.floorId === floorId && sameStop(approach.stop, at))?.entrance : undefined;
}

export function withConnectorApproach(points: Point[], floorId: string | undefined, approaches: Approach[]) {
  if (points.length < 2 || !approaches.length) return points;
  const entrance = connectorEntranceAt(points.at(-1), floorId, approaches);
  return entrance ? [...points, entrance] : points;
}
